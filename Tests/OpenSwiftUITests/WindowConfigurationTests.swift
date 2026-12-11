//
// WindowConfigurationTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

/// One case per modifier of ADR 0002, appendix A: the scene modifier changes the configuration the manager reads.
@MainActor
@Suite("WindowConfiguration")
struct WindowConfigurationTests {
    private func configuration(of scene: some Scene) -> WindowConfiguration {
        let fixture = SceneFixture(scene)
        return withExtendedLifetime(fixture) { WindowConfiguration(fixture.outputs.entries.wrappedValue[0]) }
    }

    private func base() -> some Scene {
        Window("Title", id: "w") { Text("W") }
    }

    @Test func `a scene without modifiers gets the defaults`() {
        let configuration = configuration(of: base())

        #expect(configuration.title == "Title")
        #expect(configuration.size == .content)
        #expect(configuration.position == .centered)
        #expect(configuration.minSize == nil)
        #expect(configuration.maxSize == nil)
        #expect(configuration.isResizable)
        #expect(configuration.isDecorated)
        #expect(!configuration.isFloating)
        #expect(configuration.launch == .automatic)
        #expect(configuration.restoration == .automatic)
    }

    @Test func `the title of the scene is the title of the window`() {
        #expect(configuration(of: WindowGroup("Group") { Text("G") }).title == "Group")
    }

    @Test func `default size gives A size in points`() {
        #expect(configuration(of: base().defaultSize(Size3D(width: 300, height: 200))).size == .points(Size3D(width: 300, height: 200)))
        #expect(configuration(of: base().defaultSize(width: 120, height: 80)).size == .points(Size3D(width: 120, height: 80)))
    }

    @Test func `a zero default size means the size of the content`() {
        #expect(configuration(of: base().defaultSize(width: 0, height: 0)).size == .content)
    }

    @Test func `default position gives A unit point and the unset one is centered`() {
        #expect(configuration(of: base().defaultPosition(.bottomTrailing)).position == .unit(.bottomTrailing))
        // `.topLeading` is also the default value of the key; a modifier that wrote it still counts.
        #expect(configuration(of: base().defaultPosition(.topLeading)).position == .unit(.topLeading))
        #expect(configuration(of: base()).position == .centered)
    }

    @Test func `window resizability content size fixes the size of A window with A default size`() {
        let size = Size3D(width: 300, height: 200)
        let configuration = configuration(of: base().defaultSize(size).windowResizability(.contentSize))

        #expect(configuration.minSize == size)
        #expect(configuration.maxSize == size)
        #expect(!configuration.isResizable)
    }

    @Test func `window resizability content size without A default size is not resizable either`() {
        let configuration = configuration(of: base().windowResizability(.contentSize))

        #expect(!configuration.isResizable)
        #expect(configuration.minSize == nil)
    }

    @Test func `window resizability content min size keeps the window resizable`() {
        #expect(configuration(of: base().windowResizability(.contentMinSize)).isResizable)
    }

    @Test func `hidden title bar removes the decoration`() {
        #expect(!configuration(of: base().windowStyle(.hiddenTitleBar)).isDecorated)
        #expect(configuration(of: base().windowStyle(.titleBar)).isDecorated)
    }

    @Test func `hidden system overlays remove the decoration`() {
        #expect(!configuration(of: base().persistentSystemOverlays(.hidden)).isDecorated)
        #expect(configuration(of: base().persistentSystemOverlays(.visible)).isDecorated)
    }

    @Test func `window level floating makes the window float`() {
        #expect(configuration(of: base().windowLevel(.floating)).isFloating)
        #expect(!configuration(of: base().windowLevel(.normal)).isFloating)
    }

    @Test func `launch and restoration behavior are resolved`() {
        let configuration = configuration(of: base().defaultLaunchBehavior(.suppressed).restorationBehavior(.disabled))

        #expect(configuration.launch == .suppressed)
        #expect(configuration.restoration == .disabled)
    }

    @Test func `modifiers that the window system cannot apply are stored and do not change the configuration`() {
        let plain = configuration(of: base())
        let modified = configuration(
            of: base()
                .windowIdealSize(.maximum)
                .windowManagerRole(.principal)
                .windowToolbarLabelStyle(fixed: .iconOnly)
                .windowToolbarStyle(.expanded)
                .defaultWindowPlacement { _, _ in WindowPlacement() }
                .windowIdealPlacement { _, _ in WindowPlacement() },
        )

        #expect(modified == plain)
    }

    @Test func `the outermost modifier wins`() {
        let configuration = configuration(of: base().windowLevel(.floating).windowLevel(.normal))

        #expect(!configuration.isFloating)
    }

    @Test func `equal configurations compare equal so only differences are applied`() {
        let a = configuration(of: base().windowLevel(.floating))
        let b = configuration(of: base().windowLevel(.floating))
        let c = configuration(of: base())

        #expect(a == b)
        #expect(a != c)
    }
}
