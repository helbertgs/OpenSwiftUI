//
// ViewRendererHost.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

/// Something that owns a render target and renders display lists into it.
///
/// `_HostingView` renders into a window with the OpenGL backend. `ImageRendererHost` renders into a bitmap with the software
/// backend. Both are hosts; the backend is their choice (ADR 0001, D-2).
///
/// Every host owns the ``ViewGraph`` of the view it renders.
@MainActor
protocol ViewRendererHost : AnyObject {

    /// The graph of the view this host renders.
    var viewGraph: ViewGraph { get }

    /// Device pixels per point.
    var displayScale: Double { get }

    /// Whether a frame is being rendered right now.
    var isRendering: Bool { get }

    /// Asks for a new frame. Wired to `Graph.onNeedsUpdate`.
    func invalidate()

    /// Renders one frame, asking the view graph for a new display list when `updateDisplayList` is `true`.
    ///
    /// - Parameters:
    ///   - interval: The seconds since the previous frame.
    ///   - updateDisplayList: Whether the view graph must produce a new display list first.
    ///   - targetTimestamp: When the frame is meant to reach the screen, if the host knows.
    func render(interval: Double, updateDisplayList: Bool, targetTimestamp: Double?)

    /// Renders `list`. For tests and the sample, until the view graph can produce lists (F9).
    func render(_ list: DisplayList) throws(RenderingError)
}
