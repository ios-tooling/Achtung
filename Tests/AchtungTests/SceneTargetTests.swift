//
//  SceneTargetTests.swift
//  AchtungTests
//
//  Tests for choosing which scene hosts the alert/toast window
//

#if os(iOS)
	import Testing
	@testable import Achtung

	@Suite("Scene Target Tests")
	struct SceneTargetTests {
		@Test("Prefers the active scene holding the key window")
		func prefersActiveKeyScene() {
			let scenes = [(scene: "a", isActive: true, hasKeyWindow: false), (scene: "b", isActive: true, hasKeyWindow: true)]
			#expect(Achtung.targetScene(in: scenes) == "b")
		}

		@Test("Ignores a key window in an inactive scene")
		func ignoresInactiveKeyScene() {
			let scenes = [(scene: "a", isActive: false, hasKeyWindow: true), (scene: "b", isActive: true, hasKeyWindow: false)]
			#expect(Achtung.targetScene(in: scenes) == "b")
		}

		@Test("Returns nil when no scene is active")
		func nilWhenNothingActive() {
			let scenes = [(scene: "a", isActive: false, hasKeyWindow: true), (scene: "b", isActive: false, hasKeyWindow: false)]
			#expect(Achtung.targetScene(in: scenes) == nil)
		}
	}
#endif
