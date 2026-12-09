//
// GLResourceTeardownIntegrationTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenGLFW
import OpenSpatial
import Testing
@testable import OpenSwiftUI

/// Needs a display. Set `OPENSWIFTUI_RUN_GL_TESTS=1`.
@MainActor
@Suite("GLResourceTeardownIntegration")
struct GLResourceTeardownIntegrationTests {

    @Test(.enabled(if: GLTestContext.isEnabled, "Needs a display. Set OPENSWIFTUI_RUN_GL_TESTS=1."))
    func aRealWindowIsTornDownAfterItsResources() throws {
        let platform = GLFWPlatform.shared
        try platform.acquire()
        defer { platform.release() }
        let window = try platform.createWindow(width: 32, height: 32, title: "teardown", visible: false)
        try platform.makeCurrent(window)
        let renderer = try GLRenderer()
        try renderer.render(
            GoldenScenes.record { $0.fill(Path(Rect3D(x: 2, y: 2, width: 20, height: 20)), with: .color(.red)) },
            version: .init(value: 0), size: Size3D(width: 32, height: 32), scale: 1
        )
        #expect(renderer.device.takeError() == 0)

        let deleted = GLFWWindowTeardown().destroy(window, resources: [renderer])

        #expect(deleted)
        #expect(glfwGetCurrentContext() == nil)
    }
}
