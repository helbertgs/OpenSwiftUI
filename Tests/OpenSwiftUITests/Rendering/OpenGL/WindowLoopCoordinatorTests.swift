//
// WindowLoopCoordinatorTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

/// An event-wait driver that runs one scripted step per wake-up.
/// Plays a script into `FakeWindowSystem.waitEvents`: each wait runs the next step, as events that arrived while the loop slept.
@MainActor
final class ScriptedLoopDriver {
    let system = FakeWindowSystem()
    let platform: Windowing.GLFW.Platform
    var steps: [@MainActor () -> Void]
    private(set) var waits = 0

    init(_ steps: [@MainActor () -> Void]) {
        self.steps = steps
        platform = Windowing.GLFW.Platform(system: system)
        system.onWaitEvents = { [unowned self] _ in
            waits += 1
            guard !self.steps.isEmpty else { fatalError("the loop waited after the script ended") }
            self.steps.removeFirst()()
        }
    }

    var initializeCalls: Int { system.calls.filter { $0 == .initialize }.count }
    var terminateCalls: Int { system.calls.filter { $0 == .terminate }.count }
}

@MainActor
final class FakeLoopWindow: WindowLoopWindow {
    var closeRequested = false
    private(set) var isOpen = true
    var needsDisplay = false
    private(set) var renders = 0
    private(set) var updates = 0

    func update() {
        updates += 1
        if closeRequested { isOpen = false }
    }

    func displayIfNeeded() {
        guard needsDisplay else { return }
        needsDisplay = false
        renders += 1
    }
}

@MainActor
@Suite("WindowLoopCoordinator")
struct WindowLoopCoordinatorTests {
    @Test func `one invalidation gives exactly one render`() {
        let window = FakeLoopWindow()
        let driver = ScriptedLoopDriver([
            { window.needsDisplay = true },
            {},
            { window.closeRequested = true },
        ])
        let loop = WindowLoopCoordinator(platform: driver.platform)
        loop.add(window)

        loop.run()

        #expect(window.renders == 1)
        #expect(driver.waits == 3)
    }

    @Test func `no invalidation gives zero renders`() {
        let window = FakeLoopWindow()
        let driver = ScriptedLoopDriver([{}, {}, { window.closeRequested = true }])
        let loop = WindowLoopCoordinator(platform: driver.platform)
        loop.add(window)

        loop.run()

        #expect(window.renders == 0)
    }

    @Test func `each invalidation gives one render`() {
        let window = FakeLoopWindow()
        let driver = ScriptedLoopDriver([
            { window.needsDisplay = true }, { window.needsDisplay = true }, { window.needsDisplay = true },
            { window.closeRequested = true },
        ])
        let loop = WindowLoopCoordinator(platform: driver.platform)
        loop.add(window)

        loop.run()

        #expect(window.renders == 3)
    }

    @Test func `a hosted view draws once per invalidation`() {
        let rig = WindowRenderTargetTests.Rig()
        let hosted = HostedWindow(host: rig.host)
        let driver = ScriptedLoopDriver([
            {},
            { rig.host.render(WindowRenderTargetTests.list()) },
            {},
            { hosted.closeRequested = true },
        ])
        rig.host.needsDisplay = false
        let loop = WindowLoopCoordinator(platform: driver.platform)
        loop.add(hosted)

        loop.run()

        #expect(rig.host.frameCount == 1)
        #expect(rig.window.swaps == 1)
    }

    @Test func `the loop ends when the last window closes and releases GLFW`() {
        let first = FakeLoopWindow(), second = FakeLoopWindow()
        let driver = ScriptedLoopDriver([
            { first.closeRequested = true },
            {},
            { second.closeRequested = true },
        ])
        let platform = driver.platform
        let loop = WindowLoopCoordinator(platform: platform)
        loop.add(first)
        loop.add(second)

        loop.run()

        #expect(loop.windows.isEmpty)
        #expect(driver.initializeCalls == 1)
        #expect(driver.terminateCalls == 1)
        #expect(platform.ownerCount == 0)
    }

    @Test func `a closed window is not rendered again`() {
        let closing = FakeLoopWindow(), staying = FakeLoopWindow()
        let driver = ScriptedLoopDriver([
            { closing.closeRequested = true; closing.needsDisplay = true; staying.needsDisplay = true },
            { staying.needsDisplay = true },
            { staying.closeRequested = true },
        ])
        let loop = WindowLoopCoordinator(platform: driver.platform)
        loop.add(closing)
        loop.add(staying)

        loop.run()

        #expect(closing.renders == 0)
        #expect(staying.renders == 2)
    }

    @Test func `without windows the loop returns at once and never initializes GLFW`() {
        let driver = ScriptedLoopDriver([])
        let loop = WindowLoopCoordinator(platform: driver.platform)

        loop.run()

        #expect(driver.waits == 0)
        #expect(driver.initializeCalls == 0)
    }

    @Test func `adding A window twice drives it once`() {
        let window = FakeLoopWindow()
        let driver = ScriptedLoopDriver([{ window.needsDisplay = true; window.closeRequested = false }, { window.closeRequested = true }])
        let loop = WindowLoopCoordinator(platform: driver.platform)
        loop.add(window)
        loop.add(window)

        loop.run()

        #expect(window.updates == 2)
    }
}

/// A loop window around a hosting view, the way `_Window` drives its content view.
@MainActor
final class HostedWindow: WindowLoopWindow {
    let host: _HostingView<EmptyView>
    var closeRequested = false
    private(set) var isOpen = true

    init(host: _HostingView<EmptyView>) {
        self.host = host
    }

    func update() { if closeRequested { isOpen = false } }
    func displayIfNeeded() { host.display() }
}
