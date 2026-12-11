//
// RenderSurface.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

/// What a renderer needs from the surface it draws into.
///
/// The surface that creates the window reads these before the window exists; the renderer states them, so the window
/// system never has to know which backend will draw.
struct RenderRequirements: Equatable, Sendable {
    /// The graphics API of the surface.
    enum API: Equatable, Sendable {
        /// An OpenGL core context of at least this version.
        case openGL(major: Int, minor: Int)
        /// No GPU context: the renderer draws into memory.
        case software
    }

    var api: API
    /// Multisampling of the default framebuffer.
    var samples: Int
    var stencilBits: Int
    /// Whether the framebuffer is sRGB capable.
    var sRGB: Bool

    init(api: API, samples: Int = 0, stencilBits: Int = 0, sRGB: Bool = false) {
        self.api = api
        self.samples = samples
        self.stencilBits = stencilBits
        self.sRGB = sRGB
    }
}

/// Where a renderer puts its frames: a window's framebuffer, or any other target.
///
/// A surface does not mention a window system or a graphics library; the window implements it with its own context and
/// swap calls.
@MainActor
protocol RenderSurface: AnyObject {
    /// The size of the framebuffer in pixels.
    var pixelSize: (width: Int, height: Int) { get }

    /// Makes the surface's context current on this thread, unless it already is.
    func makeCurrent() throws(RenderingError)

    /// Shows the frame that was drawn.
    func present()

    /// Sets how many vertical blanks the swap waits for. Zero does not wait.
    func setSwapInterval(_ interval: Int)
}

/// A renderer a host drives frame by frame, with the lifetime of its window.
@MainActor
protocol SurfaceRenderer: AnyObject, Rendering.OpenGL.WindowResources {
    /// Draws `list` into a target of exactly `pixelWidth × pixelHeight`, at `scale` device pixels per point.
    func render(_ list: DisplayList, pixelWidth: Int, pixelHeight: Int, scale: Double)
        throws(RenderingError)

    /// Resizes the target to a new framebuffer size. Call it with the surface's context current.
    func resizeTarget(pixelWidth: Int, pixelHeight: Int) throws(RenderingError)

    /// Copies the last frame to the surface.
    func present()
}
