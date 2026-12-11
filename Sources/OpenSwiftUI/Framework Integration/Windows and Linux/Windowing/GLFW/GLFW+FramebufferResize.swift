//
// GLFW+FramebufferResize.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

extension Windowing.GLFW {
    /// The reaction to GLFW's framebuffer-size and content-scale callbacks.
    @MainActor
    enum FramebufferResize {
        /// The framebuffer changed size: update the viewport and the color target, then invalidate.
        static func framebufferSizeChanged(
            width: Int, height: Int, on target: some FramebufferResizeTarget,
        ) {
            target.framebufferPixelSize = (width, height)
            target.resizeColorTarget()
            target.invalidate()
        }

        /// The window moved to a display with another content scale (or the scale changed): update `displayScale`, then invalidate.
        static func contentScaleChanged(
            x: Double, windowWidth: Int, on target: some FramebufferResizeTarget,
        ) {
            target.displayScale = WindowScale.displayScale(
                contentScaleX: x, framebufferWidth: target.framebufferPixelSize.width,
                windowWidth: windowWidth,
            )
            target.invalidate()
        }
    }
}
