//
//  AchtungLaunchTests.swift
//  AchtungTestingTests
//
//  What's asked for before setup has finished waits for it.
//

#if os(iOS)
	import Testing
	import UIKit
	@testable import Achtung

	extension AchtungAlertTests {
		@Suite("Launch") @MainActor struct Launch {
			@Test("Alerts and a toast asked for straight after setup appear once it's done, in order")
			func shownAfterSetup() async {
				let achtung = Achtung.instance
				// a setup still running, the app's own or an earlier test's, would end this one's wait early. Each
				// asks for the notification settings, then sleeps half a second: do the same, only longer
				await AchtungNotifications.instance.setup()
				try? await Task.sleep(nanoseconds: 1_000_000_000)

				achtung.pendingAlerts = []
				// held past the assignment: a toast still in it reads `hostWindow` as it goes
				let earlier = achtung.hostWindow
				achtung.hostWindow = nil
				earlier?.isHidden = true

				let alerts = (1...3).map { Achtung.Alert("Launch \($0)", buttons: [.ok()]) }
				achtung.setup()
				for alert in alerts { Achtung.show(alert: alert) }
				Achtung.show(toast: .init("Launch toast", .custom))

				#expect(await eventually(within: 60) { achtung.hostWindow != nil })
				#expect(await eventually { achtung.pendingAlerts.count == alerts.count })
				#expect(achtung.pendingAlerts == alerts)
				#expect(achtung.hostWindow?.isAlertVisible == true)
				#expect(await eventually { achtung.currentToast?.title == "Launch toast" })

				achtung.pendingAlerts = []
				achtung.dismissCurrentToast()
			}
		}
	}
#endif
