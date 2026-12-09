//
// WindowScale.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

/// How many device pixels a point of a window covers.
enum WindowScale {

    /// The display scale of a window.
    ///
    /// - Parameters:
    ///   - contentScaleX: The x value of `glfwGetWindowContentScale`, or `nil` when GLFW cannot tell.
    ///   - framebufferWidth: The framebuffer width in pixels.
    ///   - windowWidth: The window width in screen coordinates.
    /// - Returns: `contentScaleX` when it is a positive number. Otherwise `framebufferWidth ÷ windowWidth`. Otherwise `1`.
    static func displayScale(contentScaleX: Double?, framebufferWidth: Int, windowWidth: Int) -> Double {
        if let contentScaleX, contentScaleX.isFinite, contentScaleX > 0 {
            return contentScaleX
        }
        if framebufferWidth > 0, windowWidth > 0 {
            return Double(framebufferWidth) / Double(windowWidth)
        }
        return 1
    }
}

/// What a window host needs to follow its framebuffer.
@MainActor
protocol FramebufferResizeTarget : AnyObject {

    /// The framebuffer size in pixels.
    var framebufferPixelSize: (width: Int, height: Int) { get set }

    /// Device pixels per point.
    var displayScale: Double { get set }

    /// Makes the window's context current and resizes the color target and the viewport to `framebufferPixelSize`.
    func resizeColorTarget()

    /// Asks for a new frame.
    func invalidate()
}

/// The reaction to GLFW's framebuffer-size and content-scale callbacks.
@MainActor
enum GLFWFramebufferResize {

    /// The framebuffer changed size: update the viewport and the color target, then invalidate.
    static func framebufferSizeChanged(width: Int, height: Int, on target: some FramebufferResizeTarget) {
        target.framebufferPixelSize = (width, height)
        target.resizeColorTarget()
        target.invalidate()
    }

    /// The window moved to a display with another content scale (or the scale changed): update `displayScale`, then invalidate.
    static func contentScaleChanged(x: Double, windowWidth: Int, on target: some FramebufferResizeTarget) {
        target.displayScale = WindowScale.displayScale(
            contentScaleX: x, framebufferWidth: target.framebufferPixelSize.width, windowWidth: windowWidth
        )
        target.invalidate()
    }
}
