//
// ImageRendererHost.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import OpenSpatial

/// Renders a display list into a bitmap with the software backend.
final class ImageRendererHost: Sendable {
    /// The size, in points.
    let size: Size3D

    /// Device pixels per point.
    let scale: Double

    /// Whether the result has no transparency. It starts from opaque black instead of clear.
    let isOpaque: Bool

    /// The color mode that was asked for. `.linear` and `.extendedLinear` still produce 8-bit non-linear output.
    let colorMode: ColorRenderingMode

    /// The pixels of the last ``render(_:)``, or `nil` before the first one or after it failed.
    @MainActor private(set) var lastImage: GraphicsImage?

    @MainActor private var isRenderingFlag = false

    /// The graph of the view this host rasterizes. `nil` until ``ImageRenderer`` gives it one (US-146).
    @MainActor private(set) var graph: ViewGraph?

    @MainActor private var placeholderGraph: ViewGraph?

    init(
        size: Size3D, scale: Double = 1, isOpaque: Bool = false,
        colorMode: ColorRenderingMode = .nonLinear,
    ) {
        self.size = size
        self.scale = scale
        self.isOpaque = isOpaque
        self.colorMode = colorMode
    }

    /// Draws `list` and returns the pixels, `ceil(size × scale)` on each side.
    /// Gives the host the graph of the view it rasterizes.
    @MainActor
    func attach(_ graph: ViewGraph) {
        self.graph = graph
        graph.rendererHost = self
    }

    func rasterize(_ list: DisplayList) throws(RenderingError) -> GraphicsImage {
        var list = list
        if isOpaque {
            let black = Color.Resolved(colorSpace: .sRGB, red: 0, green: 0, blue: 0, opacity: 1)
            let frame = Rect3D(x: 0, y: 0, width: size.width, height: size.height)
            let background = DisplayList.Item(frame: frame, value: .content(.init(.color(black))))
            list.items.insert(background, at: 0)
        }
        var renderer = Software.Renderer()
        try renderer.render(list, version: .init(value: 0), size: size, scale: scale)
        return GraphicsImage(surface: renderer.surface!, scale: scale, isOpaque: isOpaque ? true : nil)
    }
}

/// `ImageRendererHost` is a host for tests and the sample until the view graph exists (F9). It rasterizes on demand and has no frame loop.
extension ImageRendererHost: @MainActor ViewRendererHost {
    /// The graph of the view, or an empty one while the host has none.
    var viewGraph: ViewGraph {
        if let graph { return graph }
        if let placeholderGraph { return placeholderGraph }
        let placeholder = ViewGraph(rootView: EmptyView(), size: size)
        placeholderGraph = placeholder
        return placeholder
    }

    var displayScale: Double { scale }

    var isRendering: Bool { isRenderingFlag }

    /// Does nothing. The image host rasterizes only when asked, and there is no view graph to ask for a display list until F9.
    func invalidate() {}

    /// Does nothing until F9, when the host starts asking its view graph for a display list. Use ``render(_:)`` meanwhile.
    func render(interval _: Double, updateDisplayList _: Bool, targetTimestamp _: Double?) {}

    /// Rasterizes `list` into ``lastImage``.
    func render(_ list: DisplayList) throws(RenderingError) {
        isRenderingFlag = true
        defer { isRenderingFlag = false }
        lastImage = nil
        lastImage = try rasterize(list)
    }
}
