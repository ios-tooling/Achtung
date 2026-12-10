//
//  Achtung.Container.swift
//
//
//  Created by ben on 8/13/20.
//

#if canImport(Combine)

import SwiftUI
import Combine

@available(macOS 10.15, iOS 13.0, *)
extension Achtung {
	struct Container: View {
		@ObservedObject var achtung = Achtung.instance
		
		public var body: some View {
			ZStack() {
				AlertLayer()

				if let toast = achtung.currentToast {
					ToastView(toast: toast)
						.zIndex(100)
				}

				if #available(iOS 17.0, macOS 14.0, watchOS 10.0, *) {
					Achtung.BubbleLayer()
						.zIndex(200)
				}
			}
			.modifier(NativeAlertHost())
			.onChange(of: achtung.pendingAlerts) { alerts in
				#if os(iOS) || os(visionOS)
					Achtung.instance.hostWindow?.isAlertVisible = !alerts.isEmpty
				#endif
			}
		}
	}
}

@available(macOS 10.15, iOS 13.0, *)
extension Achtung {
	/// The native presenter needs newer SwiftUI than the container's floor; older systems draw
	/// every alert as a card.
	struct NativeAlertHost: ViewModifier {
		func body(content: Content) -> some View {
			if #available(iOS 15.0, macOS 12, *) {
				content.modifier(NativeAlertPresenter())
			} else {
				content
			}
		}
	}
}
#endif
