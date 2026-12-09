//
// GLFWContextSelector.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@preconcurrency
import OpenGLFW

/// The GLFW calls that choose and destroy contexts, behind a seam so tests can run without a display.
@MainActor
protocol GLFWContextDriver {

    /// The window whose context is current on this thread, or `nil`.
    func currentContext() -> OpaquePointer?

    /// Makes the context of `window` current, or releases the current context when `window` is `nil`.
    func makeContextCurrent(_ window: OpaquePointer?)

    /// Destroys `window` and its context.
    func destroyWindow(_ window: OpaquePointer)
}

/// Connects the selector to the real GLFW.
@MainActor
struct GLFWSystemContextDriver : GLFWContextDriver {

    func currentContext() -> OpaquePointer? {
        glfwGetCurrentContext()
    }

    func makeContextCurrent(_ window: OpaquePointer?) {
        glfwMakeContextCurrent(window)
    }

    func destroyWindow(_ window: OpaquePointer) {
        glfwDestroyWindow(window)
    }
}

/// A context could not be selected.
enum GLFWContextSelectionError : Swift.Error, Equatable, Sendable {
    /// `glfwMakeContextCurrent` returned and the window's context is still not current.
    case selectionFailed
}

/// Makes a window's context current, and only when it is not current already.
///
/// `glfwMakeContextCurrent` is cheap on most drivers but forces a flush on some, so a frame loop that renders one window
/// after another asks the selector first.
@MainActor
final class GLFWContextSelector {

    private let driver: any GLFWContextDriver

    /// How many times the selector called `glfwMakeContextCurrent`.
    private(set) var switchCount = 0

    init(driver: any GLFWContextDriver = GLFWSystemContextDriver()) {
        self.driver = driver
    }

    /// The window whose context is current.
    var current: OpaquePointer? {
        driver.currentContext()
    }

    /// Makes the context of `window` current unless it already is.
    ///
    /// - Throws: ``GLFWContextSelectionError/selectionFailed`` when GLFW did not switch.
    func select(_ window: OpaquePointer) throws(GLFWContextSelectionError) {
        guard driver.currentContext() != window else { return }
        driver.makeContextCurrent(window)
        switchCount += 1
        guard driver.currentContext() == window else { throw .selectionFailed }
    }
}
