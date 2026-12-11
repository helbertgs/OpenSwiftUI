//
// GLFWContextSelectorTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI
import Testing

@MainActor
@Suite("Platform context selection")
struct GLFWContextSelectorTests {
    private func make(current: WindowHandle? = nil) -> (FakeWindowSystem, Windowing.GLFW.Platform) {
        let system = FakeWindowSystem()
        system.adopt(.a, current: current == .a)
        system.adopt(.b, current: current == .b)
        return (system, Windowing.GLFW.Platform(system: system))
    }

    @Test func `switches when another window is current`() throws {
        let (system, platform) = make(current: .a)

        try platform.select(.b)

        #expect(system.current == .b)
        #expect(system.makeCurrentCalls == 1)
    }

    @Test func `does not switch when the window is current`() throws {
        let (system, platform) = make(current: .a)

        try platform.select(.a)
        try platform.select(.a)

        #expect(system.makeCurrentCalls == 0)
        #expect(platform.switchCount == 0)
    }

    @Test func `alternating windows switches on every change only`() throws {
        let (system, platform) = make()

        for window in [WindowHandle.a, .a, .b, .b, .a] {
            try platform.select(window)
        }

        #expect(system.makeCurrentCalls == 3)
        #expect(platform.switchCount == 3)
    }

    @Test func `switches when no context is current`() throws {
        let (system, platform) = make(current: nil)
        try platform.select(.a)
        #expect(system.current == .a)
    }

    @Test func `reports A failed switch`() {
        let (system, platform) = make(current: .a)
        system.switchesSucceed = false

        #expect(throws: Windowing.GLFW.Platform.Error.selectionFailed) {
            try platform.select(.b)
        }
        #expect(system.current == .a)
    }
}
