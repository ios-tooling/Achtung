//
//  Achtung+HostWindow.swift
//
//
//  Created by Ben Gottlieb on 12/17/26.
//

#if canImport(Combine)
#if os(iOS) || os(visionOS)

import SwiftUI
import UIKit

/// On iOS, the overlay window is shown only while something is on it (visionOS keeps it visible). UIKit takes the status bar, home
/// indicator, screen-edge gestures and rotation from the top-most visible window, and an app's
/// later changes to them are ignored while another window is on top, so an always-visible
/// overlay would take those decisions away from the app for good.
extension Achtung {
	/// Nothing needs the overlay: no alert, no toast showing or waiting, no bubble in flight.
	var isHostWindowIdle: Bool {
		guard pendingAlerts.isEmpty, currentToast == nil, toasts.isEmpty, nextToastTimer == nil else { return false }
		if #available(iOS 17.0, *), !Bubbles.instance.live.isEmpty { return false }
		return true
	}

	/// Called before an alert, toast or bubble is added, so it animates into a visible window.
	func revealHostWindow() {
		hostWindow?.isHidden = false
	}

	/// Hides the overlay once whatever just left has finished animating out, unless something new arrived.
	func hideHostWindowWhenIdle() {
	#if os(iOS)
			Task { @MainActor in
				try? await Task.sleep(nanoseconds: UInt64(max(Achtung.hideAlertDuration, Achtung.hideToastDuration) * 1_000_000_000))
				guard let hostWindow, isHostWindowIdle else { return }
				// a native alert can still be on its way out
				if hostWindow.rootViewController?.presentedViewController != nil { return hideHostWindowWhenIdle() }
				hostWindow.isHidden = true
			}
	#endif
	}
}
#endif
#endif
