//
//  AchtungErrorHandlingTests.swift
//  AchtungTestingTests
//
//  Tests for error handling and display. On the Mac, show and do only print.
//

#if os(iOS)
	import Testing
	import Foundation
	import SwiftUI
	@testable import Achtung

	extension AchtungAlertTests {
		// inside the alert suite, so the two take turns with the shared instance
		@Suite("Error Handling Tests") @MainActor struct ErrorHandling {
			let achtung = Achtung.instance

			init() {
				achtung.configuration = .init()
				achtung.clearRecord()
				achtung.lastToast = nil
			}

			// MARK: - Error Level Tests

			@Test("Error level comparison")
			func errorLevelComparison() {
				#expect(Achtung.ErrorLevel.debug < .testing)
				#expect(Achtung.ErrorLevel.testing < .standard)
				#expect(Achtung.ErrorLevel.standard > .debug)
				#expect(Achtung.ErrorLevel.standard > .testing)
			}

			// MARK: - Error Showing Tests

			@Test("Show error with string title")
			func showErrorWithStringTitle() async {
				defer { achtung.clearToasts() }
				await Achtung.show(NSError(domain: "TestDomain", code: 456), title: "String Title")

				#expect(achtung.lastToast?.title == "String Title")
				#expect(achtung.recordedErrors.last?.title == "String Title")
			}

			// MARK: - Do Method Tests

			@Test("Do method success")
			func doMethodSuccess() async {
				var executed = false

				await Achtung.do(level: .testing) {
					executed = true
					// No error thrown
				}

				#expect(executed)
				#expect(achtung.recordedErrors.isEmpty)
			}

			@Test("Do method with error")
			func doMethodWithError() async {
				let error = NSError(domain: "TestDomain", code: 789)

				await Achtung.do(level: .testing) {
					throw error
				}

				#expect(recordedCodes == [789])
			}

			@Test("Do method async")
			func doMethodAsync() async {
				let error = NSError(domain: "AsyncDomain", code: 111)

				await Achtung.do(level: .testing) {
					try await Task.sleep(nanoseconds: 10_000_000) // 0.01 seconds
					throw error
				}

				#expect(recordedCodes == [111])
			}

			// MARK: - Error Filter Tests

			@Test("Error filter ignore")
			func errorFilterIgnore() async {
				achtung.configuration.filterError = { _ in .ignore }
				await achtung.handle(NSError(domain: "IgnoredDomain", code: 1), level: .standard)

				#expect(achtung.recordedErrors.isEmpty)
				#expect(achtung.lastToast == nil)
			}

			@Test("Error filter log")
			func errorFilterLog() async {
				achtung.configuration.filterError = { _ in .log }
				await achtung.handle(NSError(domain: "LogDomain", code: 2), level: .standard)

				// Should be recorded but not displayed
				#expect(recordedCodes == [2])
				#expect(achtung.lastToast == nil)
			}

			@Test("Error filter display")
			func errorFilterDisplay() async {
				defer { achtung.clearToasts() }
				achtung.configuration.filterError = { _ in .display }
				await achtung.handle(NSError(domain: "DisplayDomain", code: 3), level: .standard)

				// Should be recorded and displayed
				#expect(recordedCodes.contains(3))
				#expect((achtung.lastToast?.error as? NSError)?.code == 3)
			}

			@Test("Error filter replace")
			func errorFilterReplace() async {
				defer { achtung.clearToasts() }
				achtung.configuration.filterError = { _ in .replace(NSError(domain: "Replacement", code: 2)) }
				await achtung.handle(NSError(domain: "Original", code: 1), level: .standard)

				// The replacement is recorded and displayed, the original is neither
				#expect(recordedCodes.contains(2))
				#expect(!recordedCodes.contains(1))
				#expect((achtung.lastToast?.error as? NSError)?.domain == "Replacement")
			}

			private var recordedCodes: [Int] { achtung.recordedErrors.map { ($0.error as NSError).code } }

			// MARK: - Recording Once Tests

			@Test("Handle records a shown error once")
			func handleRecordsOnce() async throws {
				defer { achtung.clearToasts() }
				await achtung.handle(NSError(domain: "HandleOnce", code: 201), level: .standard, title: "Handled")

				#expect(recordedCodes == [201])
				let recorded = try #require(achtung.recordedErrors.first)
				#expect(recorded.title == "Handled")
				#expect(fileName(of: recorded) == "Achtung.swift")
				#expect(achtung.lastToast?.title == "Handled")
			}

			@Test("Do records a shown error once, where it was called")
			func doRecordsOnce() async throws {
				defer { achtung.clearToasts() }
				let line = #line + 1
				await Achtung.do(level: .standard, title: "Done") { throw NSError(domain: "DoOnce", code: 202) }

				#expect(recordedCodes == [202])
				let recorded = try #require(achtung.recordedErrors.first)
				#expect(recorded.title == "Done")
				#expect(fileName(of: recorded) == "AchtungErrorHandlingTests.swift")
				#expect(recorded.function == #function)
				#expect(recorded.line == line)
				#expect(achtung.lastToast?.title == "Done")
			}

			@Test("Async do records a shown error once, where it was called")
			func asyncDoRecordsOnce() async throws {
				defer { achtung.clearToasts() }
				let line = #line + 1
				await Achtung.do(level: .standard, title: "Done later") {
					try await Task.sleep(nanoseconds: 1_000_000)
					throw NSError(domain: "AsyncDoOnce", code: 203)
				}

				#expect(recordedCodes == [203])
				let recorded = try #require(achtung.recordedErrors.first)
				#expect(recorded.title == "Done later")
				#expect(fileName(of: recorded) == "AchtungErrorHandlingTests.swift")
				#expect(recorded.function == #function)
				#expect(recorded.line == line)
				#expect(achtung.lastToast?.title == "Done later")
			}

			@Test("Errors below the display level are recorded once and not shown")
			func belowDisplayLevelRecordsOnce() async {
				await achtung.handle(NSError(domain: "Below", code: 204), level: .testing, title: "Handled below")
				await Achtung.do(level: .testing, title: "Done below") { throw NSError(domain: "Below", code: 205) }

				#expect(recordedCodes == [204, 205])
				#expect(achtung.recordedErrors.map(\.title) == ["Handled below", "Done below"])
				#expect(achtung.recordedErrors.map(fileName) == ["Achtung.swift", "AchtungErrorHandlingTests.swift"])
				#expect(achtung.lastToast == nil)
			}

			@Test("Show records an error once, where it was called")
			func showRecordsOnce() async throws {
				defer { achtung.clearToasts() }
				let line = #line + 1
				await Achtung.show(NSError(domain: "ShowOnce", code: 206), title: "Shown")

				#expect(recordedCodes == [206])
				let recorded = try #require(achtung.recordedErrors.first)
				#expect(recorded.title == "Shown")
				#expect(fileName(of: recorded) == "AchtungErrorHandlingTests.swift")
				#expect(recorded.function == #function)
				#expect(recorded.line == line)
			}

			@Test("A toast's error is recorded once, where the toast was made")
			func toastErrorRecordsOnce() async throws {
				defer { achtung.clearToasts() }
				let line = #line + 1
				let toast = Achtung.Toast("Toasted", .custom, error: NSError(domain: "ToastOnce", code: 207))
				await achtung.show(toast: toast)

				#expect(recordedCodes == [207])
				let recorded = try #require(achtung.recordedErrors.first)
				#expect(recorded.title == "Toasted")
				#expect(fileName(of: recorded) == "AchtungErrorHandlingTests.swift")
				#expect(recorded.function == #function)
				#expect(recorded.line == line)
			}

			@Test("Do records a repeated error each time, though its second toast is dropped")
			func doTwiceRecordsTwice() async {
				defer {
					achtung.clearToasts()
					achtung.configuration = .init()
				}
				achtung.configuration.duplicateToastTimeOut = 60
				let error = NSError(domain: "DoTwice", code: 208)
				var toastIDs: [String?] = []
				for _ in 1...2 {
					await Achtung.do(level: .standard, title: "Twice") { throw error }
					toastIDs.append(achtung.lastToast?.id)
				}

				#expect(recordedCodes == [208, 208])
				#expect(achtung.recordedErrors.map(\.title) == ["Twice", "Twice"])
				#expect(achtung.recordedErrors.map(fileName) == ["AchtungErrorHandlingTests.swift", "AchtungErrorHandlingTests.swift"])
				#expect(toastIDs[0] != nil)
				#expect(toastIDs[0] == toastIDs[1])
			}

			private func fileName(of recorded: Achtung.RecordedError) -> String? { recorded.file.map { URL(fileURLWithPath: $0).lastPathComponent } }

			// MARK: - Title Tests

			enum ShowOverload: CaseIterable { case plain, accessory, leading }

			@Test("Show passes its title on", arguments: ShowOverload.allCases)
			func showPassesTitle(overload: ShowOverload) async {
				defer { achtung.clearToasts() }
				await show(overload, title: "Given title")

				#expect(achtung.lastToast?.title == "Given title")
				#expect(achtung.recordedErrors.map(\.title) == ["Given title"])
			}

			@Test("Show without waiting passes its title on", arguments: ShowOverload.allCases)
			func showWithoutWaitingPassesTitle(overload: ShowOverload) async {
				defer { achtung.clearToasts() }
				showWithoutWaiting(overload, title: "Given title")

				#expect(await eventually { !achtung.recordedErrors.isEmpty })
				#expect(achtung.lastToast?.title == "Given title")
				#expect(achtung.recordedErrors.map(\.title) == ["Given title"])
			}

			@Test("Show without a title uses the default one", arguments: ShowOverload.allCases)
			func showWithoutTitle(overload: ShowOverload) async {
				defer { achtung.clearToasts() }
				await show(overload, title: nil)

				#expect(achtung.lastToast?.title == "An error occurred")
				#expect(achtung.recordedErrors.map(\.title) == ["An error occurred"])
			}

			private func show(_ overload: ShowOverload, title: String?) async {
				let error = NSError(domain: "TitleDomain", code: 301)
				switch overload {
				case .plain: await Achtung.show(error, title: title)
				case .accessory: await Achtung.show(error, title: title, accessory: { Text("Accessory") })
				case .leading: await Achtung.show(error, title: title, leading: { Text("Leading") })
				}
			}

			private func showWithoutWaiting(_ overload: ShowOverload, title: String?) {
				let error = NSError(domain: "TitleDomain", code: 302)
				switch overload {
				case .plain: Achtung.show(error, title: title)
				case .accessory: Achtung.show(error, title: title, accessory: { Text("Accessory") })
				case .leading: Achtung.show(error, title: title, leading: { Text("Leading") })
				}
			}

			// MARK: - Error Description Tests

			@Test("Error achtung description")
			func errorAchtungDescription() {
				let error = NSError(domain: "TestDomain", code: 123, userInfo: [NSLocalizedDescriptionKey: "Test error message"])

				let description = error.achtungDescription
				#expect(!description.isEmpty)
				#expect(description.contains("Test error message"))
			}

			@Test("Error achtung description with decoding error")
			func errorAchtungDescriptionWithDecodingError() {
				// Create a simple decoding error scenario
				struct TestData: Codable {
					let value: String
				}

				let jsonData = "{\"invalid\": \"data\"}".data(using: .utf8)!

				do {
					_ = try JSONDecoder().decode(TestData.self, from: jsonData)
					Issue.record("Should have thrown decoding error")
				} catch {
					let description = error.achtungDescription
					#expect(!description.isEmpty)
					// Should have better formatting for decoding errors
				}
			}

			// MARK: - File Description Utility Tests

			@Test("File description")
			func fileDescriptionTest() {
				let description = fileDescription("TestFile.swift", "testFunction(param:)", 42)

				#expect(description.contains("TestFile.swift"))
				#expect(description.contains("42"))
				#expect(description.contains("testFunction"))
			}

			@Test("File description with no parentheses")
			func fileDescriptionWithNoParentheses() {
				let description = fileDescription("File.swift", "propertyGetter", 10)

				#expect(description.contains("File.swift"))
				#expect(description.contains("10"))
				#expect(description.contains("propertyGetter"))
			}
		}
	}

	extension Achtung {
		/// Takes down the toasts a test put up, so the next one starts without them.
		func clearToasts() {
			toasts.removeAll()
			dismissCurrentToast()
		}
	}
#endif
