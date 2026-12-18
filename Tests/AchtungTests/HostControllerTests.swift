//
//  HostControllerTests.swift
//  AchtungTests
//
//  Tests for choosing which of the app's controllers the overlay defers to
//

#if os(iOS)
	import Testing
	@testable import Achtung

	@Suite("Host Controller Tests")
	struct HostControllerTests {
		final class Node {
			var presented: Node?
			var child: Node?
		}

		@Test("Prefers the app's key window")
		func prefersKeyWindow() {
			let windows = [(window: "a", isHost: false, isKey: false, isVisible: true, isNormalLevel: true), (window: "b", isHost: false, isKey: true, isVisible: true, isNormalLevel: true)]
			#expect(Achtung.appWindow(in: windows) == "b")
		}

		@Test("Never picks the overlay, even when it is key")
		func skipsKeyOverlay() {
			let windows = [(window: "host", isHost: true, isKey: true, isVisible: true, isNormalLevel: false), (window: "app", isHost: false, isKey: false, isVisible: true, isNormalLevel: true)]
			#expect(Achtung.appWindow(in: windows) == "app")
		}

		@Test("Without a key window, takes the first visible normal-level window")
		func fallsBackToVisibleNormalWindow() {
			let windows = [(window: "hidden", isHost: false, isKey: false, isVisible: false, isNormalLevel: true), (window: "raised", isHost: false, isKey: false, isVisible: true, isNormalLevel: false), (window: "app", isHost: false, isKey: false, isVisible: true, isNormalLevel: true)]
			#expect(Achtung.appWindow(in: windows) == "app")
		}

		@Test("Returns nil when only the overlay is there")
		func nilWithOnlyOverlay() {
			let windows = [(window: "host", isHost: true, isKey: false, isVisible: true, isNormalLevel: false)]
			#expect(Achtung.appWindow(in: windows) == nil)
		}

		@Test("Follows presentations, then the child chain")
		func followsPresentedThenChildren() {
			let root = Node(), sheet = Node(), container = Node(), leaf = Node()
			root.presented = sheet
			sheet.child = container
			container.child = leaf
			root.child = Node()
			#expect(Achtung.effectiveController(from: root, presented: { $0.presented }, child: { $0.child }) === leaf)
		}

		@Test("Stops at the root when nothing is presented or delegated")
		func stopsAtRoot() {
			let root = Node()
			#expect(Achtung.effectiveController(from: root, presented: { $0.presented }, child: { $0.child }) === root)
		}

		@Test("A controller naming itself as its child ends the walk")
		func selfChildEndsWalk() {
			let root = Node()
			root.child = root
			#expect(Achtung.effectiveController(from: root, presented: { $0.presented }, child: { $0.child }) === root)
		}
	}
#endif
