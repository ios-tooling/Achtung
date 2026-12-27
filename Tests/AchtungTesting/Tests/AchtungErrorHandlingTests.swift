//
//  AchtungErrorHandlingTests.swift
//  AchtungTestingTests
//
//  Tests for error handling and display. On the Mac, show and do only print.
//

#if os(iOS)
	import Testing
	import Foundation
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
