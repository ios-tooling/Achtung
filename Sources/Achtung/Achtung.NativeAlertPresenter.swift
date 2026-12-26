//
//  Achtung.NativeAlertPresenter.swift
//  Achtung
//
//  Created by Ben Gottlieb on 9/17/26.
//

#if canImport(Combine)
import SwiftUI

@available(macOS 12, iOS 15.0, *)
extension Achtung {
	/// Presents the first pending `.native` alert as the platform's alert, over Achtung's window.
	struct NativeAlertPresenter: ViewModifier {
		@ObservedObject var achtung = Achtung.instance

		/// The alert the system is asked to have on screen.
		@State private var shown: Alert?

		private var isPresented: Binding<Bool> {
			Binding(
				get: { shown != nil },
				// the system dismisses on any button; the tap's own action has already run. It can report
				// one dismissal twice, and the second must not take the next alert
				set: { isShown in
					guard !isShown, let alert = shown else { return }
					shown = nil
					achtung.remove(alert)
				}
			)
		}

		/// Clears an alert that's no longer first in line, or puts up the one that is. An alert put up
		/// before the last has left the screen is never presented, or is dismissed along with it. The
		/// wait comes before the check as SwiftUI needs a frame to act on the nil, even with the screen clear.
		private func showNext() {
			if shown == achtung.nativeAlert { return }
			if shown != nil { return shown = nil }
			Task { @MainActor in
				repeat { try? await Task.sleep(nanoseconds: 50_000_000) } while achtung.isNativeAlertOnScreen
				if shown == nil { shown = achtung.nativeAlert }
			}
		}

		func body(content: Content) -> some View {
			content
				.alert(shown?.title ?? Text(""), isPresented: isPresented, presenting: shown) { alert in
					if let fieldInfo = alert.fieldInfo {
						if #available(iOS 16.0, macOS 13.0, *) {
							TextField(fieldInfo.placeholder, text: fieldInfo.text)
						}
					}
					ForEach(alert.buttons) { button in
						SwiftUI.Button(role: button.role) { button.pressed() } label: { button.label }
					}
				} message: { alert in
					if let message = alert.message { message }
				}
				.onAppear { showNext() }
				.onChange(of: achtung.nativeAlert) { _ in showNext() }
				.onChange(of: shown) { _ in showNext() }
		}
	}
}

@available(macOS 10.15, iOS 13.0, *)
extension Achtung {
	/// Still true while a dismissed alert is on its way out.
	var isNativeAlertOnScreen: Bool {
		#if os(iOS) || os(visionOS)
			hostWindow?.rootViewController?.presentedViewController != nil
		#else
			false
		#endif
	}
}

@available(macOS 12, iOS 15.0, *)
extension Achtung.Button {
	var role: ButtonRole? {
		switch kind {
		case .cancel: .cancel
		case .destructive: .destructive
		case .normal: nil
		}
	}
}
#endif
