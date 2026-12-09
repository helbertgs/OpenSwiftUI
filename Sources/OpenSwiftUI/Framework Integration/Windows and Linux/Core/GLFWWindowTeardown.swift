//
// GLFWWindowTeardown.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

/// The GL objects a window owns, deleted in a fixed order while its context is current.
@MainActor
protocol GLWindowResources : AnyObject {

    /// Deletes every shader program.
    func invalidateShaders()

    /// Deletes every texture.
    func deleteTextures()

    /// Deletes every framebuffer and renderbuffer.
    func deleteFramebuffers()

    /// Deletes the vertex arrays and buffers.
    func deleteBatches()
}

/// Destroys a window after its GL resources.
///
/// GL objects belong to the context of the window, so they must be deleted while that context is current and before
/// `glfwDestroyWindow`. The order is: shaders (`ShaderCache.invalidate()`), textures, FBOs, batches. The context that was
/// current before the teardown is made current again, unless it was the window's own.
@MainActor
struct GLFWWindowTeardown {

    private let driver: any GLFWContextDriver
    private let selector: GLFWContextSelector

    init(driver: any GLFWContextDriver = GLFWSystemContextDriver(), selector: GLFWContextSelector? = nil) {
        self.driver = driver
        self.selector = selector ?? GLFWContextSelector(driver: driver)
    }

    /// Deletes `resources`, then destroys `window`.
    ///
    /// When the window's context cannot be made current the resources are skipped, because deleting them in another context
    /// would delete the wrong objects. Destroying the context frees them. The window is destroyed either way.
    ///
    /// - Returns: `true` when the resources were deleted explicitly.
    @discardableResult
    func destroy(_ window: OpaquePointer, resources: [any GLWindowResources]) -> Bool {
        let previous = driver.currentContext()
        var deleted = false
        do throws(GLFWContextSelectionError) {
            try selector.select(window)
            resources.forEach { $0.invalidateShaders() }
            resources.forEach { $0.deleteTextures() }
            resources.forEach { $0.deleteFramebuffers() }
            resources.forEach { $0.deleteBatches() }
            deleted = true
        } catch {
            deleted = false
        }
        driver.destroyWindow(window)
        if let previous, previous != window {
            driver.makeContextCurrent(previous)
        }
        return deleted
    }
}
