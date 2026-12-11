//
// GLFWPlatformTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenGLFW
@testable import OpenSwiftUI
import Testing

@MainActor
@Suite("Windowing.GLFW.Platform")
struct GLFWPlatformTests {
    private func make() -> (FakeWindowSystem, Windowing.GLFW.Platform) {
        let system = FakeWindowSystem()
        return (system, Windowing.GLFW.Platform(system: system))
    }

    @Test func `acquire twice and release twice terminates once`() throws {
        let (system, platform) = make()

        try platform.acquire()
        try platform.acquire()
        #expect(system.calls.filter { $0 == .initialize }.count == 1)

        platform.release()
        #expect(!system.calls.contains(.terminate))
        platform.release()
        #expect(system.calls.filter { $0 == .terminate }.count == 1)
    }

    @Test func `extra release does nothing`() {
        let (system, platform) = make()

        platform.release()

        #expect(!system.calls.contains(.terminate))
        #expect(platform.ownerCount == 0)
    }

    @Test func `initialization failure carries the message`() {
        let (system, platform) = make()
        system.initializeSucceeds = false

        #expect(throws: Windowing.GLFW.Platform.Error.initFailed("initialize failed")) {
            try platform.acquire()
        }
        #expect(platform.ownerCount == 0)
        #expect(platform.lastErrorMessage == "initialize failed")
    }

    @Test func `initializes again after the last release`() throws {
        let (system, platform) = make()

        try platform.acquire()
        platform.release()
        try platform.acquire()

        #expect(system.calls.filter { $0 == .initialize }.count == 2)
    }

    @Test(.enabled(if: OpenGLTestContext.isEnabled, "Needs a display. Set OPENSWIFTUI_RUN_GL_TESTS=1."))
    func `real platform acquire twice release twice`() throws {
        let platform = Windowing.GLFW.Platform.shared
        let before = platform.ownerCount

        try platform.acquire()
        try platform.acquire()
        #expect(platform.ownerCount == before + 2)
        platform.release()
        platform.release()
        #expect(platform.ownerCount == before)
    }

    // MARK: - Context hints

    @Test func `window is requested as A three three core context`() {
        let hints = Dictionary(uniqueKeysWithValues: Windowing.GLFW.System.hints(for: WindowRequest(isVisible: true)).map { ($0.hint, $0.value) })

        #expect(hints[Int(GLFW_CONTEXT_VERSION_MAJOR)] == 3)
        #expect(hints[Int(GLFW_CONTEXT_VERSION_MINOR)] == 3)
        #expect(hints[Int(GLFW_OPENGL_PROFILE)] == Int(GLFW_OPENGL_CORE_PROFILE))
        #expect(hints[Int(GLFW_OPENGL_FORWARD_COMPAT)] == Int(GLFW_TRUE))
        #expect(hints[Int(GLFW_STENCIL_BITS)] == 8)
        #expect(hints[Int(GLFW_SAMPLES)] == 4)
        #expect(hints[Int(GLFW_SRGB_CAPABLE)] == Int(GLFW_TRUE))
        #expect(hints[Int(GLFW_VISIBLE)] == Int(GLFW_TRUE))
    }

    @Test func `hidden windows clear the visible hint`() {
        let hints = Dictionary(uniqueKeysWithValues: Windowing.GLFW.System.hints(for: WindowRequest(isVisible: false)).map { ($0.hint, $0.value) })

        #expect(hints[Int(GLFW_VISIBLE)] == Int(GLFW_FALSE))
    }

    @Test func `a single attempt succeeds with the request as is`() throws {
        let (system, platform) = make()

        _ = try platform.createWindow(WindowRequest(width: 8, height: 8))

        #expect(system.createRequests().count == 1)
        #expect(system.createRequests().first?.samples == 4)
    }

    @Test func `failure with multisampling retries once without it`() throws {
        let (system, platform) = make()
        system.createsWindow = { $0.samples == 0 }

        _ = try platform.createWindow(WindowRequest(width: 8, height: 8))

        #expect(system.createRequests().map(\.samples) == [4, 0])
    }

    @Test func `failure on both attempts throws with the message`() {
        let (system, platform) = make()
        system.createsWindow = { _ in false }

        #expect(throws: Windowing.GLFW.Platform.Error.windowCreationFailed("create failed")) {
            try platform.createWindow(WindowRequest(width: 8, height: 8))
        }
        #expect(system.createRequests().count == 2)
    }
}
