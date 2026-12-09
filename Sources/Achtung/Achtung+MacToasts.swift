//
//  Achtung+MacToasts.swift
//
//
//  Created by Ben Gottlieb on 12/9/26.
//

#if os(macOS)
import SwiftUI
import AppKit

extension Achtung {
	/// What the Mac's toast overlay hosts. The window is cut to the toast's size,
	/// so the toast slides in and out through its top edge.
	struct ToastLayer: View {
		@ObservedObject var achtung = Achtung.instance

		var body: some View {
			ZStack(alignment: .top) {
				if let toast = achtung.currentToast {
					ToastView(toast: toast)
				}
			}
			.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
		}
	}

	/// The Mac has no always-on overlay like iOS, so each toast gets a window
	/// sized to fit it, just under the title bar of the window the user is in.
	func openToastWindow(for toast: Toast) {
		let overlay = OverlayWindow.toast
		guard let parent = overlay.parentWindow else { return }

		let measured = NSHostingController(rootView: ToastBodyView(toast: toast)).sizeThatFits(in: CGSize(width: parent.contentLayoutRect.width, height: .greatestFiniteMagnitude))
		let size = CGSize(width: ceil(measured.width), height: ceil(measured.height))
		let isNew = overlay.contentView == nil

		overlay.open(placement: .top(size)) { Achtung.ToastLayer() }

		// Lay out the empty layer now, so the first toast animates in rather than
		// popping into a view that's never been drawn.
		if isNew { overlay.contentView?.layoutSubtreeIfNeeded() }
	}
}
#endif
