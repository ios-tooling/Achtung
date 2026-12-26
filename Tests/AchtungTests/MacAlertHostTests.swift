//
//  MacAlertHostTests.swift
//  AchtungTests
//
//  The Mac builds alert hosts on demand, on the window the user is in.
//

#if os(macOS)
import Testing
import AppKit
import SwiftUI
@testable import Achtung

@Suite("Mac Alert Hosts", .serialized)
@MainActor
struct MacAlertHostTests {
	@Test("A custom alert opens a covering overlay on the window, and closes it once gone")
	func customAlertOpensAndClosesOverlay() async {
		let window = makeWindow()
		let achtung = Achtung.instance
		defer { cleanUp(window) }

		let alert = Achtung.Alert("Card", style: .custom, buttons: [.ok()])
		achtung.pendingAlerts = [alert]

		let overlay = OverlayWindow.alerts.contentView?.window
		#expect(overlay?.parent === window)
		#expect(overlay?.frame == window.frame)
		#expect(overlay?.ignoresMouseEvents == false)
		#expect(overlay?.canBecomeKey == true)

		achtung.pendingAlerts = []
		#expect(await eventually { OverlayWindow.alerts.contentView == nil })
		#expect(window.childWindows?.isEmpty ?? true)
	}

	@Test("A native alert shows as a sheet on the window, and its presenter goes once it's gone")
	func nativeAlertAttachesPresenter() async {
		let window = makeWindow()
		let achtung = Achtung.instance
		defer { cleanUp(window) }

		let alert = Achtung.Alert("System", style: .native, buttons: [.ok()])
		achtung.pendingAlerts = [alert]

		#expect(NativeAlertAnchor.instance.view?.superview === window.contentView)
		#expect(OverlayWindow.alerts.contentView == nil)
		#expect(await eventually { window.attachedSheet != nil })

		achtung.pendingAlerts = []
		#expect(await eventually { window.attachedSheet == nil })
		#expect(await eventually { NativeAlertAnchor.instance.view == nil })
	}

	@Test("Two native alerts take turns, oldest first, each staying until its own button is pressed")
	func nativeAlertsTakeTurns() async {
		let window = makeWindow()
		let achtung = Achtung.instance
		defer { cleanUp(window) }

		achtung.pendingAlerts = [Achtung.Alert("First", style: .native, buttons: [.ok(Text("One"))]), Achtung.Alert("Second", style: .native, buttons: [.ok(Text("Two"))])]

		for (title, remaining) in [("One", 1), ("Two", 0)] {
			#expect(await eventually { sheetButton(title, on: window) != nil })
			sheetButton(title, on: window)?.performClick(nil)
			#expect(await eventually { achtung.pendingAlerts.count == remaining && sheetButton(title, on: window) == nil })
		}
		#expect(await eventually { window.attachedSheet == nil })
	}

	@Test("A native alert removed in code gives way to the next")
	func removedNativeAlertGivesWay() async {
		let window = makeWindow()
		let achtung = Achtung.instance
		defer { cleanUp(window) }
		achtung.pendingAlerts = [Achtung.Alert("First", style: .native, buttons: [.ok(Text("One"))]), Achtung.Alert("Second", style: .native, buttons: [.ok(Text("Two"))])]
		#expect(await eventually { sheetButton("One", on: window) != nil })
		achtung.remove(nil)
		#expect(await eventually { sheetButton("Two", on: window) != nil })
		achtung.remove(nil)
		#expect(await eventually { window.attachedSheet == nil })
		#expect(await eventually { NativeAlertAnchor.instance.view == nil })
	}

	private func sheetButton(_ title: String, on window: NSWindow) -> NSButton? {
		func find(in view: NSView?) -> NSButton? {
			guard let view else { return nil }
			if let button = view as? NSButton, button.title == title { return button }
			return view.subviews.lazy.compactMap { find(in: $0) }.first
		}
		return find(in: window.attachedSheet?.contentView)
	}

	private func makeWindow() -> NSWindow {
		let window = NSWindow(contentRect: CGRect(x: 100, y: 100, width: 400, height: 300), styleMask: [.titled, .closable], backing: .buffered, defer: false)
		window.isReleasedWhenClosed = false
		window.contentView = NSView()
		window.orderFront(nil)
		return window
	}

	private func cleanUp(_ window: NSWindow) {
		Achtung.instance.pendingAlerts = []
		OverlayWindow.alerts.close()
		NativeAlertAnchor.instance.remove()
		window.close()
	}

	private func eventually(_ condition: () -> Bool) async -> Bool {
		for _ in 0..<40 {
			if condition() { return true }
			try? await Task.sleep(nanoseconds: 50_000_000)
		}
		return condition()
	}
}
#endif
