//
//  Achtung.HostController.swift
//
//
//  Created by Ben Gottlieb on 12/17/26.
//

#if canImport(Combine)
#if os(iOS)

import SwiftUI
import UIKit

extension Achtung {
	/// The overlay window's root. While the overlay is up, UIKit asks this controller about the
	/// status bar, home indicator, screen-edge gestures and rotation; each answer is the app's own.
	final class HostController: UIHostingController<Achtung.Container> {
		override var prefersStatusBarHidden: Bool { appController { $0.childForStatusBarHidden }?.prefersStatusBarHidden ?? super.prefersStatusBarHidden }
		override var preferredStatusBarStyle: UIStatusBarStyle { appController { $0.childForStatusBarStyle }?.preferredStatusBarStyle ?? super.preferredStatusBarStyle }
		override var preferredStatusBarUpdateAnimation: UIStatusBarAnimation { appController { $0.childForStatusBarHidden }?.preferredStatusBarUpdateAnimation ?? super.preferredStatusBarUpdateAnimation }
		override var prefersHomeIndicatorAutoHidden: Bool { appController { $0.childForHomeIndicatorAutoHidden }?.prefersHomeIndicatorAutoHidden ?? super.prefersHomeIndicatorAutoHidden }
		override var preferredScreenEdgesDeferringSystemGestures: UIRectEdge { appController { $0.childForScreenEdgesDeferringSystemGestures }?.preferredScreenEdgesDeferringSystemGestures ?? super.preferredScreenEdgesDeferringSystemGestures }
		override var supportedInterfaceOrientations: UIInterfaceOrientationMask { appController { _ in nil }?.supportedInterfaceOrientations ?? super.supportedInterfaceOrientations }

		/// The app's controller that UIKit would consult for one of these answers if the overlay weren't there.
		private func appController(child: (UIViewController) -> UIViewController?) -> UIViewController? {
			// asked as the overlay is first shown, before this view is in it
			let host = Achtung.instance.hostWindow
			// while an alert has the overlay key, the window it took that from still answers
			let alertedWindow = host?.isKeyWindow == true ? host?.appKeyWindow : nil
			let windows = (host?.windowScene?.windows ?? []).map { (window: $0, isHost: $0 is HostWindow, isKey: $0.isKeyWindow || $0 === alertedWindow, isVisible: !$0.isHidden, isNormalLevel: $0.windowLevel == .normal) }
			guard let root = Achtung.appWindow(in: windows)?.rootViewController else { return nil }
			return Achtung.effectiveController(from: root, presented: Self.fullScreenPresentation, child: child)
		}

		/// A presented controller takes over these answers only when it covers the screen, as UIKit has it.
		private static func fullScreenPresentation(of controller: UIViewController) -> UIViewController? {
			guard let presented = controller.presentedViewController, !presented.isBeingDismissed else { return nil }
			let coversScreen = presented.modalPresentationStyle == .fullScreen || presented.modalPresentationStyle == .overFullScreen
			return coversScreen || presented.modalPresentationCapturesStatusBarAppearance ? presented : nil
		}
	}

	/// The app's key window, or failing that its first visible normal-level window; never an overlay.
	internal nonisolated static func appWindow<Window>(in windows: [(window: Window, isHost: Bool, isKey: Bool, isVisible: Bool, isNormalLevel: Bool)]) -> Window? {
		windows.first { $0.isKey && !$0.isHost }?.window ?? windows.first { !$0.isHost && $0.isVisible && $0.isNormalLevel }?.window
	}

	/// Walks down full-screen presentations, then the `childFor…` chain, the way UIKit picks who answers.
	internal nonisolated static func effectiveController<Controller: AnyObject>(from root: Controller, presented: (Controller) -> Controller?, child: (Controller) -> Controller?) -> Controller {
		var controller = root
		while let next = presented(controller) { controller = next }
		while let next = child(controller), next !== controller { controller = next }
		return controller
	}
}
#endif
#endif
