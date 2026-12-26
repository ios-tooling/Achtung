//
//  AchtungKeyWindowTests.swift
//  AchtungTestingTests
//
//  Alerts take the keyboard from the app's window and give it back; toasts never touch it.
//

#if os(iOS)
	import Testing
	import UIKit
	@testable import Achtung

	extension AchtungAlertTests {
		// inside the alert suite, so the two take turns with the shared instance
		@Suite("Key Window") @MainActor struct KeyWindow {
			let achtung = Achtung.instance
			let scene: UIWindowScene
			let host: Achtung.HostWindow
			let appWindow: UIWindow

			init() async throws {
				if achtung.hostWindow == nil { achtung.setup() }
				#expect(await eventually(within: 60) { Achtung.instance.hostWindow != nil })
				host = try #require(achtung.hostWindow)
				scene = try #require(host.windowScene)
				achtung.pendingAlerts = []
				appWindow = UIWindow(windowScene: scene)
				appWindow.rootViewController = ChromelessController()
				appWindow.makeKeyAndVisible()
			}

			@Test("An alert is key until the last one goes, then the app's field has the focus back", arguments: [Achtung.AlertStyle.custom, .native])
			func alertTakesAndReturnsKey(style: Achtung.AlertStyle) async throws {
				let field = UITextField(frame: CGRect(x: 20, y: 100, width: 200, height: 40))
				appWindow.rootViewController?.view.addSubview(field)
				#expect(field.becomeFirstResponder())

				await achtung.show(alert: .init("First", style: style, buttons: [.ok()]))
				await achtung.show(alert: .init("Second", style: style, buttons: [.ok()]))
				#expect(host.isKeyWindow)
				#expect(host.isAlertVisible)

				achtung.remove(nil)
				#expect(host.isKeyWindow)

				achtung.remove(nil)
				#expect(appWindow.isKeyWindow)
				#expect(field.isFirstResponder)
				#expect(!host.isAlertVisible)
				#expect(await eventually { host.isHidden })
				#expect(appWindow.isKeyWindow)
			}

			@Test("A toast leaves the app's window key")
			func toastLeavesKey() async {
				await achtung.show(toast: .init("Toast", .custom))
				#expect(await eventually { achtung.currentToast != nil })
				#expect(appWindow.isKeyWindow)
				achtung.dismissCurrentToast()
				#expect(await eventually { achtung.nextToastTimer == nil })
				#expect(appWindow.isKeyWindow)
			}

			@Test("A window the app makes key while an alert is up stays key")
			func keepsAppsNewKeyWindow() async {
				await achtung.show(alert: .init("Alert", buttons: [.ok()]))
				let newer = UIWindow(windowScene: scene)
				newer.makeKeyAndVisible()
				achtung.remove(nil)
				#expect(newer.isKeyWindow)
			}

			@Test("With the earlier key window gone, another of the app's windows becomes key")
			func fallsBackWhenPreviousIsGone() async {
				await achtung.show(alert: .init("Alert", buttons: [.ok()]))
				appWindow.isHidden = true
				achtung.remove(nil)
				#expect(!host.isKeyWindow)
				#expect(scene.windows.contains { $0.isKeyWindow && $0 !== host && $0 !== appWindow })
			}

			@Test("The status bar and sharing still follow the window that was key")
			func deferToPreviousKeyWindow() async {
				await achtung.show(alert: .init("Alert", buttons: [.ok()]))
				#expect(host.rootViewController?.prefersStatusBarHidden == true)
				#expect(scene.frontWindow === appWindow)
				achtung.remove(nil)
			}
		}
	}

	private final class ChromelessController: UIViewController {
		override var prefersStatusBarHidden: Bool { true }
	}

	/// Give `hostWindow` 60 seconds: `setup()` first asks for the notification settings, which can take over 10 on a fresh simulator.
	@MainActor func eventually(within seconds: Int = 3, _ condition: () -> Bool) async -> Bool {
		for _ in 0..<(seconds * 20) {
			if condition() { return true }
			try? await Task.sleep(nanoseconds: 50_000_000)
		}
		return condition()
	}
#endif
