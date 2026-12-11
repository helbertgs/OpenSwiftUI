//
// WindowScale.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

/// How many device pixels a point of a window covers.
enum WindowScale {
    /// How many screen coordinates one point covers.
    ///
    /// Screen coordinates are pixels on Windows and X11, so a point covers `contentScale` of them. On macOS they are points already.
    static func screenCoordinatesPerPoint(
        contentScale: Double, screenCoordinatesArePixels: Bool = WindowScale.screenCoordinatesArePixels,
    ) -> Double {
        guard screenCoordinatesArePixels, contentScale.isFinite, contentScale > 0 else { return 1 }
        return contentScale
    }

    #if os(macOS)
        static let screenCoordinatesArePixels = false
    #else
        static let screenCoordinatesArePixels = true
    #endif

    /// The display scale of a window.
    ///
    /// - Parameters:
    ///   - contentScaleX: The x value of `glfwGetWindowContentScale`, or `nil` when GLFW cannot tell.
    ///   - framebufferWidth: The framebuffer width in pixels.
    ///   - windowWidth: The window width in screen coordinates.
    /// - Returns: `contentScaleX` when it is a positive number. Otherwise `framebufferWidth ÷ windowWidth`. Otherwise `1`.
    static func displayScale(contentScaleX: Double?, framebufferWidth: Int, windowWidth: Int)
        -> Double
    {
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
protocol FramebufferResizeTarget: AnyObject {
    /// The framebuffer size in pixels.
    var framebufferPixelSize: (width: Int, height: Int) { get set }

    /// Device pixels per point.
    var displayScale: Double { get set }

    /// Makes the window's context current and resizes the color target and the viewport to `framebufferPixelSize`.
    func resizeColorTarget()

    /// Asks for a new frame.
    func invalidate()
}
