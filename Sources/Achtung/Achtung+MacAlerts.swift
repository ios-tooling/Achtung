//
//  Achtung+MacAlerts.swift
//
//
//  Created by Ben Gottlieb on 12/10/26.
//

#if os(macOS)
import SwiftUI
import AppKit

extension Achtung {
	/// The Mac has no always-on overlay like iOS, so alerts get their hosts on
	/// demand: Achtung's cards get a window covering the one the user is in; native
	/// alerts get a presenter inside that window, so the system sheet attaches to it.
	/// Called before `pendingAlerts` changes, so a new card animates into a layer
	/// that's already been drawn.
	func updateAlertHosts(for alerts: [Alert]) {
		if alerts.contains(where: { style(of: $0) == .custom }) {
			let overlay = OverlayWindow.alerts
			let isNew = overlay.contentView == nil
			overlay.open(placement: .cover) {
				ZStack { Achtung.AlertLayer() }
					.frame(maxWidth: .infinity, maxHeight: .infinity)
			}
			if isNew { overlay.contentView?.layoutSubtreeIfNeeded() }
		}
		if alerts.contains(where: { style(of: $0) == .native }) {
			NativeAlertAnchor.instance.attach(to: OverlayWindow.alerts.parentWindow)
		}
		closeIdleAlertHosts()
	}

	/// Hosts are let go once the last alert's dismissal has played out.
	private func closeIdleAlertHosts() {
		Task { @MainActor in
			try? await Task.sleep(nanoseconds: UInt64(Achtung.hideAlertDuration * 1_000_000_000))
			if customAlerts.isEmpty { OverlayWindow.alerts.close() }
			if nativeAlert == nil { NativeAlertAnchor.instance.detach() }
		}
	}
}

/// An invisible SwiftUI view inside the user's window that carries the native
/// alert presenter, so the alert shows as that window's own sheet, exactly as an
/// `.alert` in the app's own views would.
@MainActor final class NativeAlertAnchor {
	static let instance = NativeAlertAnchor()

	private(set) var view: NSView?
	private var sheetObserver: (any NSObjectProtocol)?

	private init() { }

	func attach(to window: NSWindow?) {
		if view?.window?.isVisible == true { return }
		remove()
		guard let contentView = window?.contentView else { return }
		let host = NSHostingView(rootView: Color.clear.modifier(Achtung.NativeAlertHost()))
		host.frame = .zero
		contentView.addSubview(host)
		view = host
	}

	/// Pulling the presenter while its sheet is still up strands the sheet on the
	/// window, so if one is showing, this waits for it to go.
	func detach() {
		stopObservingSheet()
		guard let window = view?.window, window.attachedSheet != nil else { return remove() }
		let instance = self
		sheetObserver = NotificationCenter.default.addObserver(forName: NSWindow.didEndSheetNotification, object: window, queue: .main) { _ in
			Task { @MainActor in
				if Achtung.instance.nativeAlert == nil { instance.detach() }
			}
		}
	}

	func remove() {
		stopObservingSheet()
		view?.removeFromSuperview()
		view = nil
	}

	private func stopObservingSheet() {
		if let sheetObserver { NotificationCenter.default.removeObserver(sheetObserver) }
		sheetObserver = nil
	}
}
#endif
