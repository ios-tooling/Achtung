//
//  AchtungNativeAlertTests.swift
//  AchtungTestingTests
//
//  What the system has on screen for pending native alerts, not just what's pending.
//

#if os(iOS)
	import Testing
	import UIKit
	@testable import Achtung

	extension AchtungAlertTests {
		@Suite("Native Alerts") @MainActor struct NativeAlerts {
			let achtung = Achtung.instance

			@Test("Native alerts take turns on screen, then the overlay lets go")
			func takeTurns() async throws {
				if achtung.hostWindow == nil { achtung.setup() }
				#expect(await eventually(within: 60) { Achtung.instance.hostWindow != nil })
				let host = try #require(achtung.hostWindow)
				achtung.pendingAlerts = []
				#expect(await eventually { host.rootViewController?.presentedViewController == nil })

				await achtung.show(alert: .init("First", style: .native, buttons: [.ok()]))
				await achtung.show(alert: .init("Second", style: .native, buttons: [.ok()]))
				#expect(await eventually { alertTitle(in: host) == "First" })

				achtung.remove(nil)
				#expect(await eventually { alertTitle(in: host) == "Second" })
				#expect(host.isKeyWindow)

				achtung.remove(nil)
				#expect(await eventually { host.rootViewController?.presentedViewController == nil })
				#expect(await eventually { host.isHidden })
				#expect(!host.isKeyWindow)
			}

			private func alertTitle(in host: UIWindow) -> String? {
				guard let alert = host.rootViewController?.presentedViewController as? UIAlertController, !alert.isBeingDismissed else { return nil }
				return alert.title
			}
		}
	}
#endif
