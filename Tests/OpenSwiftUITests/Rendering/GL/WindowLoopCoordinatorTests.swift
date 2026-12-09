//
// WindowLoopCoordinatorTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
import Testing
@testable import OpenSwiftUI

/// An event-wait driver that runs one scripted step per wake-up.
@MainActor
final class ScriptedLoopDriver : WindowLoopDriver {
    var steps: [@MainActor () -> Void]
    private(set) var waits = 0

    init(_ steps: [@MainActor () -> Void]) {
        self.steps = steps
    }

    func waitEvents() {
        waits += 1
        guard !steps.isEmpty else { fatalError("the loop waited after the script ended") }
        steps.removeFirst()()
    }
}

/// A window that counts renders and closes on request.
@MainActor
final class FakeLoopWindow : WindowLoopWindow {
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

    @Test func oneInvalidationGivesExactlyOneRender() {
        let window = FakeLoopWindow()
        let driver = ScriptedLoopDriver([
            { window.needsDisplay = true },
            { },
            { window.closeRequested = true },
        ])
        let loop = WindowLoopCoordinator(driver: driver, platform: GLFWPlatform(driver: FakeGLFWDriver()))
        loop.add(window)

        loop.run()

        #expect(window.renders == 1)
        #expect(driver.waits == 3)
    }

    @Test func noInvalidationGivesZeroRenders() {
        let window = FakeLoopWindow()
        let driver = ScriptedLoopDriver([{ }, { }, { window.closeRequested = true }])
        let loop = WindowLoopCoordinator(driver: driver, platform: GLFWPlatform(driver: FakeGLFWDriver()))
        loop.add(window)

        loop.run()

        #expect(window.renders == 0)
    }

    @Test func eachInvalidationGivesOneRender() {
        let window = FakeLoopWindow()
        let driver = ScriptedLoopDriver([
            { window.needsDisplay = true }, { window.needsDisplay = true }, { window.needsDisplay = true },
            { window.closeRequested = true },
        ])
        let loop = WindowLoopCoordinator(driver: driver, platform: GLFWPlatform(driver: FakeGLFWDriver()))
        loop.add(window)

        loop.run()

        #expect(window.renders == 3)
    }

    @Test func aHostedViewDrawsOncePerInvalidation() {
        let rig = WindowRenderTargetTests.Rig()
        let hosted = HostedWindow(host: rig.host)
        let driver = ScriptedLoopDriver([
            { },
            { rig.host.render(WindowRenderTargetTests.list()) },
            { },
            { hosted.closeRequested = true },
        ])
        rig.host.needsDisplay = false
        let loop = WindowLoopCoordinator(driver: driver, platform: GLFWPlatform(driver: FakeGLFWDriver()))
        loop.add(hosted)

        loop.run()

        #expect(rig.host.frameCount == 1)
        #expect(rig.window.swaps == 1)
    }

    @Test func theLoopEndsWhenTheLastWindowClosesAndReleasesGLFW() throws {
        let glfw = FakeGLFWDriver()
        let platform = GLFWPlatform(driver: glfw)
        let first = FakeLoopWindow(), second = FakeLoopWindow()
        let driver = ScriptedLoopDriver([
            { first.closeRequested = true },
            { },
            { second.closeRequested = true },
        ])
        let loop = WindowLoopCoordinator(driver: driver, platform: platform)
        loop.add(first)
        loop.add(second)

        loop.run()

        #expect(loop.windows.isEmpty)
        #expect(glfw.initializeCalls == 1)
        #expect(glfw.terminateCalls == 1)
        #expect(platform.ownerCount == 0)
    }

    @Test func aClosedWindowIsNotRenderedAgain() {
        let closing = FakeLoopWindow(), staying = FakeLoopWindow()
        let driver = ScriptedLoopDriver([
            { closing.closeRequested = true; closing.needsDisplay = true; staying.needsDisplay = true },
            { staying.needsDisplay = true },
            { staying.closeRequested = true },
        ])
        let loop = WindowLoopCoordinator(driver: driver, platform: GLFWPlatform(driver: FakeGLFWDriver()))
        loop.add(closing)
        loop.add(staying)

        loop.run()

        #expect(closing.renders == 0)
        #expect(staying.renders == 2)
    }

    @Test func withoutWindowsTheLoopReturnsAtOnceAndNeverInitializesGLFW() {
        let glfw = FakeGLFWDriver()
        let driver = ScriptedLoopDriver([])
        let loop = WindowLoopCoordinator(driver: driver, platform: GLFWPlatform(driver: glfw))

        loop.run()

        #expect(driver.waits == 0)
        #expect(glfw.initializeCalls == 0)
    }

    @Test func addingAWindowTwiceDrivesItOnce() {
        let window = FakeLoopWindow()
        let driver = ScriptedLoopDriver([{ window.needsDisplay = true; window.closeRequested = false }, { window.closeRequested = true }])
        let loop = WindowLoopCoordinator(driver: driver, platform: GLFWPlatform(driver: FakeGLFWDriver()))
        loop.add(window)
        loop.add(window)

        loop.run()

        #expect(window.updates == 2)
    }
}

/// A loop window around a hosting view, the way `_Window` drives its content view.
@MainActor
final class HostedWindow : WindowLoopWindow {
    let host: _HostingView<EmptyView>
    var closeRequested = false
    private(set) var isOpen = true

    init(host: _HostingView<EmptyView>) {
        self.host = host
    }

    func update() { if closeRequested { isOpen = false } }
    func displayIfNeeded() { host.display() }
}
