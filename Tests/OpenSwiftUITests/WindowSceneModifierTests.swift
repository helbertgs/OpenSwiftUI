//
// WindowSceneModifierTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

/// Every window modifier of a scene writes a key into the environment of the scene entry (ADR 0002, appendix A).
@MainActor
@Suite("WindowSceneModifier")
struct WindowSceneModifierTests {
    private func environment(of scene: some Scene) -> EnvironmentValues? {
        let fixture = SceneFixture(scene)
        return withExtendedLifetime(fixture) { fixture.outputs.entries.wrappedValue.first?.environment }
    }

    private func base() -> some Scene {
        Window("W", id: "w") { Text("W") }
    }

    @Test func `default size writes the size in points`() {
        #expect(environment(of: base().defaultSize(Size3D(width: 300, height: 200)))?.windowDefaultSize == Size3D(width: 300, height: 200))
        #expect(environment(of: base().defaultSize(width: 120, height: 80))?.windowDefaultSize == Size3D(width: 120, height: 80))
        #expect(environment(of: base())?.windowDefaultSize == nil)
    }

    @Test func `default position writes the unit point`() {
        #expect(environment(of: base().defaultPosition(.bottomTrailing))?.defaultScenePosition == .bottomTrailing)
    }

    @Test func `default window placement and ideal placement write their closures`() {
        let placement = environment(of: base().defaultWindowPlacement { _, _ in WindowPlacement() })
        let ideal = environment(of: base().windowIdealPlacement { _, _ in WindowPlacement() })

        #expect(placement?.defaultSceneWindowPlacement != nil)
        #expect(placement?.defaultSceneWindowIdealPlacement == nil)
        #expect(ideal?.defaultSceneWindowIdealPlacement != nil)
    }

    @Test func `window resizability writes the role`() {
        #expect(environment(of: base().windowResizability(.contentSize))?.windowResizability == .contentSize)
        #expect(environment(of: base())?.windowResizability == nil)
    }

    @Test func `window ideal size writes it`() {
        #expect(environment(of: base().windowIdealSize(.maximum))?.defaultSceneIdealSize.guts == WindowIdealSize.maximum.guts)
    }

    @Test func `window style writes the style by type`() {
        let environment = environment(of: base().windowStyle(.hiddenTitleBar))

        #expect(environment?.windowStyle is HiddenTitleBarWindowStyle)
    }

    @Test func `persistent system overlays writes the visibility`() {
        #expect(environment(of: base().persistentSystemOverlays(.hidden))?.defaultPersistentSystemOverlays == .hidden)
        #expect(environment(of: base())?.defaultPersistentSystemOverlays == .automatic)
    }

    @Test func `window level writes the level`() {
        #expect(environment(of: base().windowLevel(.floating))?.defaulScenetWindowLevel == .floating)
    }

    @Test func `window manager role is stored`() {
        #expect(environment(of: base().windowManagerRole(.principal))?.windowManagerRole.guts == WindowManagerRole.principal.guts)
    }

    @Test func `launch and restoration behavior are stored`() {
        let environment = environment(of: base().defaultLaunchBehavior(.suppressed).restorationBehavior(.disabled))

        #expect(environment?.sceneLaunchBehavior.role == SceneLaunchBehavior.suppressed.role)
        #expect(environment?.sceneRestorationBehavior.role == SceneRestorationBehavior.disabled.role)
    }

    @Test func `toolbar label style is stored`() {
        #expect(environment(of: base().windowToolbarLabelStyle(fixed: .iconOnly))?.windowToolbarLabelStyle == .iconOnly)
    }

    @Test func `transform environment changes the inherited value`() {
        let environment = environment(
            // The inner modifier sees what the outer one wrote, as in SwiftUI.
            of: base()
                .transformEnvironment(\.windowDefaultSize) { size in
                    size = size.map { Size3D(width: $0.width * 2, height: $0.height) }
                }
                .environment(\.windowDefaultSize, Size3D(width: 100, height: 100)),
        )

        #expect(environment?.windowDefaultSize == Size3D(width: 200, height: 100))
    }

    @Test func `the outer modifier wins`() {
        let environment = environment(of: base().windowLevel(.floating).windowLevel(.normal))

        #expect(environment?.defaulScenetWindowLevel == .normal)
    }

    @Test func `modifiers apply to every entry of A tuple`() {
        struct Two: Scene {
            var body: some Scene {
                Window("A", id: "a") { Text("A") }
                Window("B", id: "b") { Text("B") }
            }
        }
        let fixture = SceneFixture(Two().windowLevel(.floating))

        let levels = withExtendedLifetime(fixture) { fixture.outputs.entries.wrappedValue.map(\.environment.defaulScenetWindowLevel) }
        #expect(levels == [.floating, .floating])
    }

    @Test func `a changed modifier value reaches the entry`() {
        struct Dynamic: Scene {
            var level: WindowLevel
            var body: some Scene { Window("D", id: "d") { Text("D") }.windowLevel(level) }
        }
        let fixture = SceneFixture(Dynamic(level: .normal))
        #expect(fixture.outputs.entries.wrappedValue.first?.environment.defaulScenetWindowLevel == .normal)

        fixture.update(Dynamic(level: .floating))

        #expect(fixture.outputs.entries.wrappedValue.first?.environment.defaulScenetWindowLevel == .floating)
    }

    @Test func `dialog icon is only for dialogs`() {
        let environment = environment(of: base().dialogIcon(Image(systemName: "x")))

        #expect(environment?.dialogIcon != nil)
        #expect(environment?.windowStyle == nil)
        #expect(environment?.windowDefaultSize == nil)
    }

    @Test func `an observable object is stored by type`() {
        final class Model: Observable {}
        let model = Model()

        let environment = environment(of: base().environment(model))

        #expect(environment?[observable: EnvironmentObservableSlot<Model>()] === model)
    }
}
