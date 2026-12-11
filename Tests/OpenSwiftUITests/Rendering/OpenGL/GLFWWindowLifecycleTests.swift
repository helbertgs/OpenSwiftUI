//
// GLFWWindowLifecycleTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI
import Testing

@MainActor
@Suite("WindowLifecycle")
struct GLFWWindowLifecycleTests {
    private func make(current: WindowHandle?) -> (FakeWindowSystem, Windowing.GLFW.Platform) {
        let system = FakeWindowSystem()
        system.adopt(.a, current: current == .a)
        system.adopt(.b, current: current == .b)
        return (system, Windowing.GLFW.Platform(system: system))
    }

    @Test func `selects the window before deleting and destroys afterwards`() {
        let (system, platform) = make(current: .b)
        let resources = RecordingWindowResources(system: system)

        let deleted = platform.destroy(.a, resources: [resources])

        #expect(deleted)
        #expect(system.log.first?.hasPrefix("makeCurrent") == true)
        #expect(system.log.dropFirst().prefix(4) == ["shaders", "textures", "fbos", "batches"])
        #expect(system.log[5] == "destroyWindow")
        #expect(system.destroyed == [.a])
    }

    @Test func `restores the context that was current`() {
        let (system, platform) = make(current: .b)

        platform.destroy(.a, resources: [])

        #expect(system.current == .b)
    }

    @Test func `leaves no context current when the destroyed window was current`() {
        let (system, platform) = make(current: .a)

        platform.destroy(.a, resources: [])

        #expect(system.current == nil)
        #expect(system.makeCurrentCalls == 0)
    }

    @Test func `skips the deletions but still destroys when the context cannot be selected`() {
        let (system, platform) = make(current: .b)
        system.switchesSucceed = false
        let resources = RecordingWindowResources(system: system)

        let deleted = platform.destroy(.a, resources: [resources])

        #expect(deleted == false)
        #expect(system.log.contains("shaders") == false)
        #expect(system.destroyed == [.a])
    }
}
