//
//  Achtung+Setup.swift
//  
//
//  Created by Ben Gottlieb on 12/6/21.
//

#if canImport(Combine)
#if os(iOS) || os(visionOS)

import SwiftUI
import Combine
import UIKit

@available(macOS 10.15, iOS 13.0, *)
public extension Achtung {
	static var isInPreview: Bool { ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1" }

	
	var isSetup: Bool {
		if hostWindow == nil {
			if !Self.isInPreview {
				print("#### Achtung was not successfully set up. Please call Achtung.instance.setup(scene:) at init time ###")
			}
			return false
		}
		return true
	}
	
	@MainActor func add(toScene: UIWindowScene?) {
		if hostWindow != nil { return }				 // already added
		guard let scene = toScene ?? firstWindowScene else {
			if !Self.isInPreview {
				print("#### Unable to find a window scene, no Achtung for you! ####")
			}
			return
		}
		
		let window = HostWindow(windowScene: scene)
		window.windowLevel = .statusBar
		#if os(iOS)
			window.rootViewController = HostController(rootView: Achtung.Container())
		#else
			window.rootViewController = UIHostingController(rootView: Achtung.Container())
		#endif
		window.rootViewController?.view.backgroundColor = .clear
//		window.rootViewController?.view.isUserInteractionEnabled = true
		self.hostWindow = window
		// shown just long enough to draw the empty container, so the first alert or toast is a
		// change to it and animates in; after that it's only shown while in use (see revealHostWindow)
		window.isHidden = false
		window.layoutIfNeeded()
		hideHostWindowWhenIdle()
	}

	/// Moves the idle host window to the scene the user is in, so alerts and toasts appear where they're looking.
	@MainActor internal func moveHostWindowToActiveScene() {
		guard let hostWindow, pendingAlerts.isEmpty, currentToast == nil, toasts.isEmpty else { return }
		let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
		let candidates = scenes.map { scene in
			(scene: scene, isActive: scene.activationState == .foregroundActive, hasKeyWindow: scene.windows.contains { $0.isKeyWindow && !($0 is HostWindow) })
		}
		guard let target = Self.targetScene(in: candidates), target != hostWindow.windowScene else { return }
		hostWindow.windowScene = target
		hostWindow.frame = target.coordinateSpace.bounds
	}

	/// Prefers an active scene holding the key window, then any active scene; nil means leave the window where it is.
	internal nonisolated static func targetScene<Scene>(in scenes: [(scene: Scene, isActive: Bool, hasKeyWindow: Bool)]) -> Scene? {
		scenes.first { $0.isActive && $0.hasKeyWindow }?.scene ?? scenes.first { $0.isActive }?.scene
	}

	var firstWindowScene: UIWindowScene? {
		UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
	}

	class HostWindow: UIWindow {
		var isEnabled: Bool { isAlertVisible || activeToastFrame.height > 0 }
		var activeToastFrame = CGRect.zero
		/// An alert takes the keyboard from the app, as the system's own does; toasts and bubbles never do.
		var isAlertVisible = false {
			didSet {
				if isAlertVisible == oldValue { return }
				if isAlertVisible { takeKey() } else { returnKey() }
			}
		}
		private weak var previousKeyWindow: UIWindow?

		/// The app's window that has, or gets back, key status: the one it was taken from, unless that's gone.
		var appKeyWindow: UIWindow? {
			let windows = windowScene?.windows.filter { $0 !== self && !$0.isHidden } ?? []
			return windows.first { $0 === previousKeyWindow } ?? windows.first { $0.windowLevel == .normal }
		}

		private func takeKey() {
			previousKeyWindow = windowScene?.windows.first { $0.isKeyWindow }
			makeKey()
		}

		/// Leaves key status alone if the app has since given it to another window.
		private func returnKey() {
			if isKeyWindow { appKeyWindow?.makeKey() }
			previousKeyWindow = nil
		}

		public override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
			guard let hitView = super.hitTest(point, with: event) else { return nil }
			if isEnabled, isAlertVisible { return hitView }
			if !isEnabled { return nil }
			if activeToastFrame.contains(point) { return hitView }
			return rootViewController?.view == hitView ? nil : hitView
		}
	}
}
#else
@available(macOS 10.15, iOS 13.0, *)
public extension Achtung {
}
#endif
#endif
