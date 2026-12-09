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

	/// How the overlay sits on its parent.
	enum Placement {
		/// Covers the whole parent, title bar included, and lets every click through.
		case fill
		/// Cut to `size`, centred on the parent just under its title bar or toolbar.
		/// It takes clicks, so only the toast itself blocks the window beneath.
		case top(CGSize)
	}

	private var overlay: NSWindow?
	private var placement = Placement.fill
	private var resizeObserver: (any NSObjectProtocol)?

	private init() { }

	/// The window the user is looking at. Chosen only when an overlay is built,
	/// so content already in flight isn't yanked to a newly focused window. A toast
	/// can arrive while the app is in the background, its window still in view.
	private var targetWindow: NSWindow? {
		NSApplication.shared.keyWindow ?? NSApplication.shared.mainWindow ?? NSApplication.shared.orderedWindows.first { $0.isVisible && $0.canBecomeMain }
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

		let window = NSWindow(contentRect: parent.frame, styleMask: .borderless, backing: .buffered, defer: false)
		window.isOpaque = false
		window.backgroundColor = .clear
		window.hasShadow = false
		if case .fill = placement { window.ignoresMouseEvents = true }
		window.collectionBehavior = [.transient, .ignoresCycle, .fullScreenAuxiliary]
		window.contentView = NSHostingView(rootView: content())
		window.setFrame(frame(on: parent), display: false)
		parent.addChildWindow(window, ordered: .above)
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
		overlay.parent?.removeChildWindow(overlay)
		overlay.orderOut(nil)
		self.overlay = nil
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
		overlay.setFrame(frame(on: parent), display: true)
	}

	/// `contentLayoutRect` is in window coordinates (bottom-left origin), so it's
	/// shifted by the parent's screen origin.
	private func frame(on parent: NSWindow) -> CGRect {
		switch placement {
		case .fill: return parent.frame
		case .top(let size):
			let layout = parent.contentLayoutRect
			let x = parent.frame.minX + layout.midX - size.width / 2
			let y = parent.frame.minY + layout.maxY - size.height
			return CGRect(x: x, y: y, width: size.width, height: size.height)
		}
	}
}
#endif
