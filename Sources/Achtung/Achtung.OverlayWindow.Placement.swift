//
//  Achtung.OverlayWindow.Placement.swift
//
//
//  Created by Ben Gottlieb on 12/10/26.
//

#if os(macOS)
import AppKit

extension OverlayWindow {
	/// How the overlay sits on its parent.
	enum Placement {
		/// Covers the whole parent, title bar included, and lets every click through.
		case fill
		/// Cut to `size`, centred on the parent just under its title bar or toolbar.
		/// It takes clicks, so only the toast itself blocks the window beneath.
		case top(CGSize)
		/// Covers the whole parent, title bar included, takes every click and
		/// becomes key, so nothing beneath it can be used while it's up.
		case cover

		var passesClicksThrough: Bool {
			if case .fill = self { return true }
			return false
		}

		var becomesKey: Bool {
			if case .cover = self { return true }
			return false
		}

		/// `contentLayoutRect` is in window coordinates (bottom-left origin), so it's
		/// shifted by the parent's screen origin.
		@MainActor func frame(on parent: NSWindow) -> CGRect {
			switch self {
			case .fill, .cover: return parent.frame
			case .top(let size):
				let layout = parent.contentLayoutRect
				let x = parent.frame.minX + layout.midX - size.width / 2
				let y = parent.frame.minY + layout.maxY - size.height
				return CGRect(x: x, y: y, width: size.width, height: size.height)
			}
		}
	}

	/// Borderless windows refuse key status; an overlay holding a text field needs it.
	final class KeyableWindow: NSWindow {
		override var canBecomeKey: Bool { true }
	}
}
#endif
