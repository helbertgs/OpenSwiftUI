//
// GLFWPlatform.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@preconcurrency
import OpenGLAD
import OpenGLFW
import Synchronization

/// The GLFW calls that ``GLFWPlatform`` needs, behind a seam so tests can run without a display.
@MainActor
protocol GLFWPlatformDriver {

    /// Installs the error callback and initializes GLFW. Returns `false` when initialization fails.
    func initialize() -> Bool

    /// Terminates GLFW.
    func terminate()

    /// The message of the last error GLFW reported, if any.
    var lastErrorMessage: String? { get }

    /// Resets every window hint to its default.
    func defaultWindowHints()

    /// Sets one window hint for the next window.
    func windowHint(_ hint: Int, _ value: Int)

    /// Creates a window, or returns `nil` when GLFW cannot.
    func createWindow(width: Int, height: Int, title: String) -> OpaquePointer?

    /// Makes the context of `window` current and loads the OpenGL functions. Returns `false` on failure.
    func makeCurrentAndLoadGL(_ window: OpaquePointer) -> Bool
}

/// Initializes GLFW once per process, counts its owners, and creates windows with the OpenGL 3.3 core hints.
///
/// Every window and every test context goes through this type, so `glfwInit` runs for the first owner and
/// `glfwTerminate` runs when the last owner releases.
@MainActor
final class GLFWPlatform {

    /// A failure while starting GLFW or creating a context.
    enum Error : Swift.Error, Equatable, Sendable {
        /// `glfwInit` failed. The text is the last GLFW error message.
        case initFailed(String)
        /// `glfwCreateWindow` failed. The text is the last GLFW error message.
        case windowCreationFailed(String)
        /// The OpenGL function loader failed after the context was made current.
        case glLoaderFailed
    }

    /// The instance shared by every window in the process.
    static let shared = GLFWPlatform(driver: GLFWSystemDriver())

    private let driver: any GLFWPlatformDriver

    /// How many owners hold GLFW initialized.
    private(set) var ownerCount = 0

    init(driver: any GLFWPlatformDriver) {
        self.driver = driver
    }

    /// The message of the last error GLFW reported, if any.
    var lastErrorMessage: String? {
        driver.lastErrorMessage
    }

    /// Takes one ownership of GLFW. The first call initializes it.
    func acquire() throws(GLFWPlatform.Error) {
        if ownerCount == 0, !driver.initialize() {
            throw .initFailed(driver.lastErrorMessage ?? "glfwInit failed")
        }
        ownerCount += 1
    }

    /// Gives one ownership back. The last release terminates GLFW.
    func release() {
        guard ownerCount > 0 else { return }
        ownerCount -= 1
        if ownerCount == 0 {
            driver.terminate()
        }
    }

    // MARK: - Windows

    /// Creates a window with an OpenGL 3.3 core, forward-compatible, stencil-8, sRGB-capable context.
    ///
    /// It asks for 4 samples first. If GLFW cannot create such a window, it retries once with no multisampling.
    /// GLFW must already be acquired.
    func createWindow(width: Int, height: Int, title: String, visible: Bool = true) throws(GLFWPlatform.Error) -> OpaquePointer {
        if let window = createWindow(width: width, height: height, title: title, visible: visible, samples: 4) {
            return window
        }
        if let window = createWindow(width: width, height: height, title: title, visible: visible, samples: 0) {
            return window
        }
        throw .windowCreationFailed(driver.lastErrorMessage ?? "glfwCreateWindow failed")
    }

    /// Makes `window`'s context current and loads the OpenGL functions.
    func makeCurrent(_ window: OpaquePointer) throws(GLFWPlatform.Error) {
        guard driver.makeCurrentAndLoadGL(window) else {
            throw .glLoaderFailed
        }
    }

    private func createWindow(width: Int, height: Int, title: String, visible: Bool, samples: Int) -> OpaquePointer? {
        driver.defaultWindowHints()
        driver.windowHint(Int(GLFW_CONTEXT_VERSION_MAJOR), 3)
        driver.windowHint(Int(GLFW_CONTEXT_VERSION_MINOR), 3)
        driver.windowHint(Int(GLFW_OPENGL_PROFILE), Int(GLFW_OPENGL_CORE_PROFILE))
        driver.windowHint(Int(GLFW_OPENGL_FORWARD_COMPAT), Int(GLFW_TRUE))
        driver.windowHint(Int(GLFW_STENCIL_BITS), 8)
        driver.windowHint(Int(GLFW_SAMPLES), samples)
        driver.windowHint(Int(GLFW_SRGB_CAPABLE), Int(GLFW_TRUE))
        driver.windowHint(Int(GLFW_VISIBLE), visible ? Int(GLFW_TRUE) : Int(GLFW_FALSE))
        return driver.createWindow(width: width, height: height, title: title)
    }
}

/// The last message from the GLFW error callback. The callback is a C function with no context, so this is process-wide.
private enum GLFWErrorLog {
    static let message = Mutex<String?>(nil)
}

/// Connects the platform to the real GLFW and glad.
@MainActor
private struct GLFWSystemDriver : GLFWPlatformDriver {

    func initialize() -> Bool {
        GLFWErrorLog.message.withLock { $0 = nil }
        glfwSetErrorCallback { code, description in
            let text = description.map { String(cString: $0) } ?? "GLFW error \(code)"
            GLFWErrorLog.message.withLock { $0 = text }
        }
        return glfwInit() == GLFW_TRUE
    }

    func terminate() {
        glfwTerminate()
    }

    var lastErrorMessage: String? {
        GLFWErrorLog.message.withLock { $0 }
    }

    func defaultWindowHints() {
        glfwDefaultWindowHints()
    }

    func windowHint(_ hint: Int, _ value: Int) {
        glfwWindowHint(Int32(hint), Int32(value))
    }

    func createWindow(width: Int, height: Int, title: String) -> OpaquePointer? {
        glfwCreateWindow(Int32(width), Int32(height), title, nil, nil)
    }

    func makeCurrentAndLoadGL(_ window: OpaquePointer) -> Bool {
        glfwMakeContextCurrent(window)
        return gladLoaderLoadGL() != 0
    }
}
