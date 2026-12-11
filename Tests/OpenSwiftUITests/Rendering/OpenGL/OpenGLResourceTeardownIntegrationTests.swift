//
// OpenGLResourceTeardownIntegrationTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

/// Needs a display. Set `OPENSWIFTUI_RUN_GL_TESTS=1`.
@MainActor
@Suite("GLResourceTeardownIntegration")
struct OpenGLResourceTeardownIntegrationTests {
    @Test(.enabled(if: OpenGLTestContext.isEnabled, "Needs a display. Set OPENSWIFTUI_RUN_GL_TESTS=1."))
    func `a real window is torn down after its resources`() throws {
        let platform = Windowing.GLFW.Platform.shared
        try platform.acquire()
        defer { platform.release() }
        let window = try platform.createWindow(WindowRequest(title: "teardown", width: 32, height: 32, isVisible: false))
        platform.makeCurrent(window)
        #expect(Rendering.OpenGL.Renderer.loadFunctions())
        let renderer = try Rendering.OpenGL.Renderer()
        try renderer.render(
            GoldenScenes.record { $0.fill(Path(Rect3D(x: 2, y: 2, width: 20, height: 20)), with: .color(.red)) },
            version: .init(value: 0), size: Size3D(width: 32, height: 32), scale: 1,
        )
        #expect(renderer.device.takeError() == 0)

        let deleted = platform.destroy(window, resources: [renderer])

        #expect(deleted)
        #expect(platform.current == nil)
    }
}
