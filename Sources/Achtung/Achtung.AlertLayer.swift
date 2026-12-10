//
//  Achtung.AlertLayer.swift
//
//
//  Created by Ben Gottlieb on 12/10/26.
//

#if canImport(Combine)

import SwiftUI
import Combine

@available(macOS 10.15, iOS 13.0, *)
extension Achtung {
	/// Achtung's own alert cards, stacked over a dimming scrim. iOS draws it in its
	/// overlay window's container; the Mac gives it a window of its own.
	struct AlertLayer: View {
		@ObservedObject var achtung = Achtung.instance

		@ViewBuilder var alerts: some View {
			if #available(iOS 14.0, *) {
				let custom = achtung.customAlerts
				let count = custom.count - 1
				ForEach(custom.indices, id: \.self) { index in
					Achtung.AlertView(alert: custom[count - index])
						.offset(x: -CGFloat(count - index) * 10, y: -CGFloat(count - index) * 10)
				}
			}
		}

		var body: some View {
			// native alerts dim the screen themselves; the scrim is for Achtung's own cards
			if !achtung.customAlerts.isEmpty {
				Rectangle()
					.fill(Color.black.opacity(0.5))
					.ignoresSafeArea(.all)
					.allowsHitTesting(true)
					.transition(.opacity)
					.onTapGesture {
						if let first = Achtung.instance.customAlerts.first, first.tapOutsideToDismiss {
							Achtung.instance.remove(first)
						}
					}

				alerts
			}
		}
	}
}
#endif
