//
//  Achtung.OverlayWindow.swift
//
//
//  Created by Ben Gottlieb on 8/26/26.
//

#if os(macOS)
import SwiftUI
import AppKit

/// A transparent, borderless window parented to whichever window the user is
/// working in. Being a child window means it rides along when that window moves
/// and orders above it — including over the title bar, which a view inside the
/// window could never reach.
@MainActor final class OverlayWindow {
	static let bubbles = OverlayWindow()
	static let toast = OverlayWindow()
	static let alerts = OverlayWindow()

	private var overlay: NSWindow?
	private var placement = Placement.fill
	private var resizeObserver: (any NSObjectProtocol)?

	private init() { }

	/// The window the user is looking at. Chosen only when an overlay is built,
	/// so content already in flight isn't yanked to a newly focused window. A toast
	/// can arrive while the app is in the background, its window still in view.
	/// An alert overlay holding key status stands in for the window beneath it.
	private var targetWindow: NSWindow? {
		let key = NSApplication.shared.keyWindow.map { ($0 as? KeyableWindow)?.parent ?? $0 }
		return key ?? NSApplication.shared.mainWindow ?? NSApplication.shared.orderedWindows.first { $0.isVisible && $0.canBecomeMain }
	}

	var hasTargetWindow: Bool { overlay != nil || targetWindow != nil }

	/// The window this overlay rides on, or would if it were opened now.
	var parentWindow: NSWindow? { overlay?.parent ?? targetWindow }

	/// The hosting view; nil until the overlay is built.
	var contentView: NSView? { overlay?.contentView }

	/// `content` is only used when the window is first built; after that a call
	/// just moves the existing overlay to the new placement.
	func open<Content: View>(placement: Placement, content: () -> Content) {
		self.placement = placement
		// The window we were riding on closed out from under us; start over
		// against whatever the user is looking at now.
		if overlay != nil, overlay?.parent == nil { close() }
		if overlay != nil {
			matchParentFrame()
			return
		}
		guard let parent = targetWindow else { return }

		let windowType = placement.becomesKey ? KeyableWindow.self : NSWindow.self
		let window = windowType.init(contentRect: parent.frame, styleMask: .borderless, backing: .buffered, defer: false)
		window.isOpaque = false
		window.backgroundColor = .clear
		window.hasShadow = false
		window.ignoresMouseEvents = placement.passesClicksThrough
		window.collectionBehavior = [.transient, .ignoresCycle, .fullScreenAuxiliary]
		window.contentView = NSHostingView(rootView: content())
		window.setFrame(placement.frame(on: parent), display: false)
		parent.addChildWindow(window, ordered: .above)
		if placement.becomesKey { window.makeKey() }
		overlay = window

		let instance = self
		resizeObserver = NotificationCenter.default.addObserver(forName: NSWindow.didResizeNotification, object: parent, queue: .main) { _ in
			Task { @MainActor in instance.matchParentFrame() }
		}
	}

	func close() {
		if let resizeObserver { NotificationCenter.default.removeObserver(resizeObserver) }
		resizeObserver = nil
		guard let overlay else { return }
		let parent = overlay.parent
		let wasKey = overlay.isKeyWindow
		parent?.removeChildWindow(overlay)
		overlay.orderOut(nil)
		self.overlay = nil
		if wasKey { parent?.makeKey() }
	}

	/// How much taller the parent's frame is than the content it hosts. Zero for
	/// a window drawing its content full-size behind the title bar.
	var titleBarInset: CGSize {
		guard let parent = parentWindow else { return .zero }
		let content = parent.contentRect(forFrameRect: parent.frame)
		return CGSize(width: 0, height: max(0, parent.frame.height - content.height))
	}

	private func matchParentFrame() {
		guard let overlay, let parent = overlay.parent else { return }
		overlay.setFrame(placement.frame(on: parent), display: true)
	}
}
#endif
