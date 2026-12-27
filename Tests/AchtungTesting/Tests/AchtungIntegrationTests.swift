//
//  AchtungIntegrationTests.swift
//  AchtungTestingTests
//
//  Integration tests for the Achtung framework. On the Mac, show and do only print errors.
//

#if os(iOS)
	import Testing
	import Foundation
	import SwiftUI
	@testable import Achtung

	extension AchtungAlertTests {
		// inside the alert suite, so the two take turns with the shared instance
		@Suite("Integration Tests") @MainActor struct Integration {
			let achtung = Achtung.instance

			init() {
				// showing something waits for a setup that's running, but is dropped without a window
				if achtung.hostWindow == nil { achtung.setup() }
				achtung.configuration = .init()
				achtung.clearRecord()
				achtung.pendingAlerts.removeAll()
				achtung.clearToasts()
			}

			// MARK: - Complete Error Flow Tests

			@Test("Complete error handling flow")
			func completeErrorHandlingFlow() async {
				defer { achtung.clearToasts() }
				let error = NSError(domain: "IntegrationTest", code: 1, userInfo: [NSLocalizedDescriptionKey: "Integration test error"])
				await achtung.handle(error, level: .standard, title: "Test Error")

				#expect(achtung.recordedErrors.contains { ($0.error as NSError).code == 1 })
				#expect(await eventually { achtung.currentToast?.message == "Integration test error" })
			}

			@Test("Toast and alert simultaneously")
			func toastAndAlertSimultaneously() async {
				defer {
					achtung.clearToasts()
					achtung.pendingAlerts.removeAll()
				}
				let alert = Achtung.Alert("Alert Title", message: Text("Alert Message"), buttons: [.ok()])
				await achtung.show(toast: .init("Toast Message", .custom))
				await achtung.show(alert: alert)

				#expect(await eventually { achtung.currentToast?.title == "Toast Message" })
				#expect(achtung.pendingAlerts == [alert])
			}

			@Test("Multiple errors with different levels")
			func multipleErrorsWithDifferentLevels() async {
				defer { achtung.clearToasts() }
				achtung.configuration.errorDisplayLevel = .testing

				await Achtung.show(NSError(domain: "Debug", code: 1), level: .debug, title: "Debug")
				await Achtung.show(NSError(domain: "Testing", code: 2), level: .testing, title: "Testing")
				await Achtung.show(NSError(domain: "Standard", code: 3), level: .standard, title: "Standard")

				// Below the display level, an error is only printed
				#expect(achtung.toasts.map(\.title) == ["Testing", "Standard"])
			}

			// MARK: - Error Filter Integration Tests

			@Test("Error filter with multiple errors")
			func errorFilterWithMultipleErrors() async {
				var filterCallCount = 0

				achtung.configuration.filterError = { error in
					filterCallCount += 1
					return (error as NSError).code == 1 ? .ignore : .display
				}

				await achtung.handle(NSError(domain: "Filter", code: 1))
				await achtung.handle(NSError(domain: "Filter", code: 2))

				#expect(filterCallCount == 2)
				// Only the second should be recorded (the first was ignored)
				#expect(recordedCodes == [2])
			}

			// MARK: - Toast Queue Integration Tests

			@Test("Toast queue processing")
			func toastQueueProcessing() async {
				for i in 1...3 {
					await achtung.show(toast: .init("Toast \(i)", .custom, duration: 0.1))
				}
				#expect(achtung.toasts.count == 3)

				// Each has its turn, then goes
				#expect(await eventually(within: 10) { achtung.toasts.isEmpty && achtung.currentToast == nil })
			}

			// MARK: - Alert Tag Deduplication Integration Tests

			@Test("Alert deduplication with same tag")
			func alertDeduplicationWithSameTag() async {
				defer { achtung.pendingAlerts.removeAll() }
				let first = Achtung.Alert("First", tag: "duplicate-alert", buttons: [.ok()])
				await achtung.show(alert: first)
				await achtung.show(alert: .init("Second", tag: "duplicate-alert", buttons: [.ok()]))

				#expect(achtung.pendingAlerts == [first])
			}

			@Test("Alert with different tags")
			func alertWithDifferentTags() async {
				defer { achtung.pendingAlerts.removeAll() }
				let alerts = [Achtung.Alert("Alert 1", tag: "tag1", buttons: [.ok()]), Achtung.Alert("Alert 2", tag: "tag2", buttons: [.ok()])]
				for alert in alerts { await achtung.show(alert: alert) }

				#expect(achtung.pendingAlerts == alerts)
			}

			// MARK: - Error Recording Integration Tests

			@Test("Error recording with limit")
			func errorRecordingWithLimit() async {
				achtung.configuration.recordedErrorLimit = 3

				// Record more than the limit
				for i in 1...5 {
					await Achtung.recordError(NSError(domain: "Limit", code: i))
				}

				// Should only keep the most recent 3
				#expect(recordedCodes == [3, 4, 5])
				achtung.configuration = .init()
			}

			// MARK: - Do Method Integration Tests

			@Test("Do method with complex scenario")
			func doMethodWithComplexScenario() async {
				var successCount = 0

				for i in 1...5 {
					await Achtung.do {
						if i % 2 == 0 { throw NSError(domain: "DoMethod", code: i) }
						successCount += 1
					}
				}

				#expect(successCount == 3) // 1, 3, 5 succeed
				#expect(recordedCodes == [2, 4])
			}

			private var recordedCodes: [Int] { achtung.recordedErrors.map { ($0.error as NSError).code } }

			// MARK: - Color Configuration Tests

			@Test("Default colors")
			func defaultColors() {
				#expect(achtung.configuration.alertBackgroundColor == .black)
				#expect(achtung.configuration.alertForegroundColor == .white)
				#expect(achtung.configuration.toastBackgroundColor == .black)
				#expect(achtung.configuration.toastForegroundColor == .white)
			}

			@Test("Custom color configuration")
			func customColorConfiguration() {
				var configuration = Achtung.Configuration()
				configuration.alertBackgroundColor = .blue
				configuration.alertForegroundColor = .yellow
				configuration.toastBackgroundColor = .green
				configuration.toastForegroundColor = .red
				achtung.load(configuration: configuration)

				#expect(achtung.configuration.alertBackgroundColor == .blue)
				#expect(achtung.configuration.alertForegroundColor == .yellow)
				#expect(achtung.configuration.toastBackgroundColor == .green)
				#expect(achtung.configuration.toastForegroundColor == .red)

				achtung.load(configuration: .init())
			}

			// MARK: - Singleton Pattern Tests

			@Test("Singleton instance")
			func singletonInstance() {
				#expect(Achtung.instance === achtung)
			}
		}
	}
#endif
