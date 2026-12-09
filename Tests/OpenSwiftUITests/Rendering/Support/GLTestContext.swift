//
// GLTestContext.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import OpenGLFW
@testable import OpenSwiftUI

/// A hidden OpenGL 3.3 core context for the opt-in GL tests.
///
/// Set `OPENSWIFTUI_RUN_GL_TESTS=1` to run them. They need a display and a GPU driver.
@MainActor
final class GLTestContext {

    /// Whether the opt-in GL tests are switched on.
    nonisolated static var isEnabled: Bool {
        ProcessInfo.processInfo.environment["OPENSWIFTUI_RUN_GL_TESTS"] == "1"
    }

    private let window: OpaquePointer

    /// Creates a hidden window and makes its context current.
    static func make(width: Int, height: Int) throws(GLFWPlatform.Error) -> GLTestContext {
        try GLFWPlatform.shared.acquire()
        let window: OpaquePointer
        do throws(GLFWPlatform.Error) {
            window = try GLFWPlatform.shared.createWindow(width: width, height: height, title: "GLTestContext", visible: false)
        } catch {
            GLFWPlatform.shared.release()
            throw error
        }
        do throws(GLFWPlatform.Error) {
            try GLFWPlatform.shared.makeCurrent(window)
        } catch {
            glfwDestroyWindow(window)
            GLFWPlatform.shared.release()
            throw error
        }
        return GLTestContext(window: window)
    }

    private init(window: OpaquePointer) {
        self.window = window
    }

    isolated deinit {
        glfwDestroyWindow(window)
        GLFWPlatform.shared.release()
    }
}
