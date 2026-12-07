//
// SceneEnvironmentTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 3, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Testing
@testable import OpenSwiftUI

/// The environment reaches scenes as an attribute, so inherited values flow
/// down and scene modifiers can derive new environments from them.
@MainActor
struct SceneEnvironmentTests {

    @Test func windowForwardsTheInheritedEnvironment() {
        var inherited = EnvironmentValues()
        inherited.platformSystem = .linux
        let fixture = SceneFixture(makeWindow(), environment: inherited)

        #expect(fixture.outputs.environmentValues.wrappedValue.platformSystem == .linux)
    }

    @Test func windowEnvironmentFollowsInheritedChanges() {
        let fixture = SceneFixture(makeWindow())

        // Reading first registers the dependency on the inherited environment.
        #expect(fixture.outputs.environmentValues.wrappedValue.dialogSeverity == .automatic)

        fixture.setInherited(DialogSeverityKey.self, to: .critical)

        #expect(
            fixture.outputs.environmentValues.wrappedValue.dialogSeverity == .critical,
            "Changing the inherited environment must reach the window"
        )
    }

    @Test func environmentModifierOverridesTheInheritedValue() {
        var inherited = EnvironmentValues()
        inherited.platformSystem = .macOS
        let fixture = SceneFixture(
            makeWindow().environment(\.platformSystem, .windows),
            environment: inherited
        )

        #expect(fixture.outputs.environmentValues.wrappedValue.platformSystem == .windows)
    }

    @Test func environmentModifierDoesNotMutateTheInheritedEnvironment() {
        var inherited = EnvironmentValues()
        inherited.platformSystem = .macOS
        let fixture = SceneFixture(
            makeWindow().environment(\.platformSystem, .windows),
            environment: inherited
        )

        #expect(fixture.outputs.environmentValues.wrappedValue.platformSystem == .windows)
        #expect(
            fixture.inputs.environment.wrappedValue.platformSystem == .macOS,
            "A derived environment must be a new value, not an in-place edit of its parent"
        )
    }

    @Test func environmentModifierKeepsOtherInheritedValues() {
        var inherited = EnvironmentValues()
        inherited.dialogSeverity = .critical
        let fixture = SceneFixture(
            makeWindow().environment(\.platformSystem, .windows),
            environment: inherited
        )
        let environment = fixture.outputs.environmentValues.wrappedValue

        #expect(environment.platformSystem == .windows)
        #expect(environment.dialogSeverity == .critical)
    }

    @Test func environmentModifierFollowsInheritedChanges() {
        let fixture = SceneFixture(makeWindow().environment(\.platformSystem, .windows))

        #expect(fixture.outputs.environmentValues.wrappedValue.dialogSeverity == .automatic)

        fixture.setInherited(DialogSeverityKey.self, to: .critical)
        let environment = fixture.outputs.environmentValues.wrappedValue

        #expect(environment.dialogSeverity == .critical, "The derived environment must keep following its parent")
        #expect(environment.platformSystem == .windows)
    }

    @Test func environmentModifierFollowsTheModifierValue() {
        let fixture = SceneFixture(makeWindow().environment(\.platformSystem, .windows))

        #expect(fixture.outputs.environmentValues.wrappedValue.platformSystem == .windows)

        fixture.update(makeWindow().environment(\.platformSystem, .linux))

        #expect(fixture.outputs.environmentValues.wrappedValue.platformSystem == .linux)
    }

    @Test func nestedEnvironmentModifiersApplyInnerToOuter() {
        let scene = makeWindow()
            .environment(\.platformSystem, .windows)
            .environment(\.dialogSeverity, .critical)
        let environment = SceneFixture(scene).outputs.environmentValues.wrappedValue

        #expect(environment.platformSystem == .windows)
        #expect(environment.dialogSeverity == .critical)
    }

    // MARK: - Helpers

    private func makeWindow() -> Window<Text> {
        Window("title", id: "id") { Text("content") }
    }
}
