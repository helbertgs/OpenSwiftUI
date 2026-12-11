//
// OpenGLTestContext.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
@testable import OpenSwiftUI

/// A hidden OpenGL 3.3 core context for the opt-in GL tests.
///
/// Set `OPENSWIFTUI_RUN_GL_TESTS=1` to run them. They need a display and a GPU driver.
@MainActor
final class OpenGLTestContext {
    /// Whether the opt-in GL tests are switched on.
    nonisolated static var isEnabled: Bool {
        ProcessInfo.processInfo.environment["OPENSWIFTUI_RUN_GL_TESTS"] == "1"
    }

    private let window: WindowHandle

    /// Creates a hidden window and makes its context current.
    static func make(width: Int, height: Int) throws(RenderingError) -> OpenGLTestContext {
        let platform = Windowing.GLFW.Platform.shared
        do throws(Windowing.GLFW.Platform.Error) { try platform.acquire() } catch { throw .surfaceUnavailable("\(error)") }
        let window: WindowHandle
        do throws(Windowing.GLFW.Platform.Error) {
            window = try platform.createWindow(WindowRequest(title: "OpenGLTestContext", width: width, height: height, isVisible: false))
        } catch {
            platform.release()
            throw .surfaceUnavailable("\(error)")
        }
        platform.makeCurrent(window)
        guard Rendering.OpenGL.Renderer.loadFunctions() else {
            platform.system.destroyWindow(window)
            platform.release()
            throw .glLoaderFailed
        }
        return OpenGLTestContext(window: window)
    }

    private init(window: WindowHandle) {
        self.window = window
    }

    isolated deinit {
        let platform = Windowing.GLFW.Platform.shared
        platform.system.destroyWindow(window)
        platform.release()
    }
}
