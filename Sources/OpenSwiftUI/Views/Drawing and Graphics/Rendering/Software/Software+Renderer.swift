//
// Software+Renderer.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import Foundation
import OpenSpatial

extension Software {

    /// Draws a display list on the CPU into a `Pixel.Surface`.
    struct Renderer : DisplayListRenderer, Sendable {

        /// The result of the last `render`, with row 0 at the top.
        private(set) var surface: Pixel.Surface?

        init() {}

        nonisolated mutating func render(_ list: DisplayList, version: DisplayList.Version, size: Size3D, scale: Double) throws(RenderingError) {
            let (width, height) = try DisplayListTraversal.pixelSize(of: size, scale: scale)
            guard let target = Pixel.Surface(width: width, height: height) else {
                throw .surfaceTooLarge(width: width, height: height)
            }
            var engine = Engine(target: target, origin: (0, 0), rootWidth: width, rootHeight: height)
            let state = State(scale: scale, clip: Software.Clip(region: target.region))
            try engine.draw(list, state)
            surface = engine.target
        }

        /// Renders a list and returns the surface.
        static func render(_ list: DisplayList, size: Size3D, scale: Double = 1) throws(RenderingError) -> Pixel.Surface {
            var renderer = Software.Renderer()
            try renderer.render(list, version: .init(value: 0), size: size, scale: scale)
            return renderer.surface!
        }

        typealias State = TraversalState<Software.Clip>

        /// One drawing target and the code that draws into it.
        struct Engine {
            var target: Pixel.Surface
            /// The device position of the target's top-left pixel.
            let origin: (x: Int, y: Int)
            /// The size of the root surface; device coordinates never leave it.
            let rootWidth: Int
            let rootHeight: Int

            var region: Pixel.Region {
                Pixel.Region(minX: origin.x, minY: origin.y, maxX: origin.x + target.width, maxY: origin.y + target.height)
            }

            // MARK: Walking

            mutating func draw(_ list: DisplayList, _ state: State) throws(RenderingError) {
                for item in list.items { try draw(item, state) }
            }

            mutating func draw(_ item: DisplayList.Item, _ state: State) throws(RenderingError) {
                switch item.value {
                case .empty:
                    break
                case .content(let content):
                    try drawContent(content.value, frame: item.frame, state)
                case .effect(let effect, let sub):
                    try drawEffect(effect, sub, state)
                }
            }

            mutating func drawEffect(_ effect: DisplayList.Effect, _ sub: DisplayList, _ state: State) throws(RenderingError) {
                switch effect {
                case .identity, .transform, .blendMode:
                    try draw(sub, state.pushing(effect))
                case .opacity(let x):
                    let pushed = state.pushing(effect)
                    if sub.items.count <= 1 {
                        try draw(sub, pushed)
                    } else {
                        // Several children must not show through each other: draw them as one layer.
                        var inner = state
                        inner.opacity = 1
                        inner.blendMode = .normal
                        try drawGroup(sub, state: inner, opacity: pushed.opacity, blendMode: state.blendMode)
                    }
                case .clip(let path, let style, let options):
                    try draw(sub, clipped(state, path: path, evenOdd: style.isEOFilled, inverse: options.contains(.inverse)))
                case .mask(let mask, let options):
                    try draw(sub, try masked(state, by: mask, inverse: options.contains(.inverse)))
                case .compositingGroup:
                    var inner = state
                    inner.opacity = 1
                    inner.blendMode = .normal
                    try drawGroup(sub, state: inner, opacity: state.opacity, blendMode: state.blendMode)
                case .filter(let filter):
                    try drawFiltered(sub, filter: filter, state)
                }
            }

            // MARK: Content

            mutating func drawContent(_ value: DisplayList.Content.Value, frame: Rect3D, _ state: State) throws(RenderingError) {
                switch value {
                case .color(let color):
                    guard !frame.isNull else { return }
                    try fill(Path(frame), evenOdd: false, paint: Software.Paint(color: color), state)
                case .image(let image, let drawing):
                    try drawImage(image, drawing, state)
                case .text(let text, let origin):
                    try drawText(text, origin: origin, state)
                case .shape(let path, let shading, let style):
                    guard let paint = try Software.Paint(shading, transform: state.transform) else { return }
                    switch style {
                    case .fill(let fillStyle):
                        try fill(path, evenOdd: fillStyle.isEOFilled, paint: paint, state)
                    case .stroke(let stroke):
                        let t = state.transform.components2D
                        let scale = max(1e-6, max((t.a * t.a + t.b * t.b).squareRoot(), (t.c * t.c + t.d * t.d).squareRoot()))
                        // Outline in user space so a non-uniform scale keeps its elliptical pen, then fill the outline.
                        let outline = Stroker.Cache.shared.outline(of: path, style: stroke, tolerance: Stroker.defaultTolerance / scale)
                        try fill(outline, evenOdd: false, paint: paint, state)
                    }
                }
            }

            mutating func fill(_ path: Path, evenOdd: Bool, paint: Software.Paint, antialiased: Bool = true, _ state: State) throws(RenderingError) {
                guard let mask = CoverageMask(path: path, transform: state.transform, evenOdd: evenOdd, width: rootWidth, height: rootHeight) else { return }
                fill(mask: mask, paint: paint, antialiased: antialiased, state)
            }

            /// Composites `paint` through a ready coverage mask, with the state's clip, opacity and blend mode.
            mutating func fill(mask: CoverageMask, paint: Software.Paint, antialiased: Bool = true, _ state: State) {
                guard let area = mask.bounds.intersection(state.clip.region)?.intersection(region) else { return }
                let opacity = state.opacity
                let opaque: Pixel? = {
                    guard let c = paint.solid, c.w * opacity >= 1, state.blendMode == .normal else { return nil }
                    return Software.Composition.store(SIMD4(c.x, c.y, c.z, 1), format: target.format)
                }()
                for y in area.minY..<area.maxY {
                    for x in area.minX..<area.maxX {
                        var m = Int(mask.values[(y - mask.bounds.minY) * mask.bounds.width + (x - mask.bounds.minX)])
                        if !antialiased { m = m >= 128 ? 255 : 0 }
                        guard m > 0 else { continue }
                        let clipCoverage = Int(state.clip.coverage(x: x, y: y))
                        guard clipCoverage > 0 else { continue }
                        let coverage = (m == 255 && clipCoverage == 255) ? 255 : (m * clipCoverage + 127) / 255
                        if coverage == 255, let opaque {
                            target.setPixel(opaque, x: x - origin.x, y: y - origin.y)
                            continue
                        }
                        var source = paint.color(x: x, y: y)
                        source.w *= opacity
                        Software.Composition.composite(source: source, coverage: Double(coverage) / 255, blendMode: state.blendMode,
                                                      into: &target, x: x - origin.x, y: y - origin.y)
                    }
                }
            }

            // MARK: Clips and masks

            func clipped(_ state: State, path: Path, evenOdd: Bool, inverse: Bool) -> State {
                var next = state
                let polylines = PathFlattener.Cache.shared.flatten(path, transform: state.transform)
                if !inverse, let rect = Self.alignedRect(of: polylines) {
                    next.clip = state.clip.intersecting(region: rect)
                    return next
                }
                let mask = CoverageMask(polylines: polylines, evenOdd: evenOdd, width: rootWidth, height: rootHeight)
                next.clip = state.clip.intersecting(mask: mask, inverse: inverse)
                return next
            }

            /// The pixel region of an axis-aligned rectangle whose edges sit exactly on pixel boundaries, or `nil`.
            static func alignedRect(of polylines: [PathFlattener.Polyline]) -> Pixel.Region? {
                guard polylines.count == 1 else { return nil }
                var points = polylines[0].points
                if points.count == 5, points[0] == points[4] { points.removeLast() }
                guard points.count == 4 else { return nil }
                let xs = Set(points.map(\.x)), ys = Set(points.map(\.y))
                guard xs.count == 2, ys.count == 2 else { return nil }
                let x0 = xs.min()!, x1 = xs.max()!, y0 = ys.min()!, y1 = ys.max()!
                // Every corner must be one of the four combinations.
                for p in points where !(xs.contains(p.x) && ys.contains(p.y)) { return nil }
                guard Set(points.map { [$0.x, $0.y] }).count == 4 else { return nil }
                for v in [x0, x1, y0, y1] where v != v.rounded() || abs(v) > 1e9 { return nil }
                return Pixel.Region(minX: Int(x0), minY: Int(y0), maxX: Int(x1), maxY: Int(y1))
            }

            mutating func masked(_ state: State, by list: DisplayList, inverse: Bool) throws(RenderingError) -> State {
                var next = state
                let area = state.clip.region.intersection(region)
                guard let area, let alpha = Pixel.Surface(width: area.width, height: area.height, format: .alpha8) else {
                    next.clip = inverse ? state.clip : .empty
                    return next
                }
                var inner = Engine(target: alpha, origin: (area.minX, area.minY), rootWidth: rootWidth, rootHeight: rootHeight)
                var maskState = state
                maskState.clip = Software.Clip(region: area)
                maskState.opacity = 1
                maskState.blendMode = .normal
                try inner.draw(list, maskState)
                let drawn = inner.target
                next.clip = state.clip.intersecting(alpha: { x, y in
                    drawn.pixel(x: x - area.minX, y: y - area.minY)?.alpha ?? 0
                }, inverse: inverse)
                return next
            }

            // MARK: Groups

            /// Draws `list` into a temporary surface, then composites it.
            mutating func drawGroup(
                _ list: DisplayList,
                state: State,
                opacity: Double,
                blendMode: GraphicsContext.BlendMode,
                margin: Double = 0,
                process: ((inout Pixel.Surface) -> Void)? = nil
            ) throws(RenderingError) {
                guard var (layer, area) = try renderLayer(list, state: state, margin: margin) else { return }
                process?(&layer)
                composite(layer, at: area, clip: state.clip, opacity: opacity, blendMode: blendMode)
            }

            /// Renders `list` into a new transparent surface and returns it with its device position.
            ///
            /// The surface covers the device bounds of the list, widened by `margin` and cut to this target.
            /// It is not cut to the clip when `margin` is positive, because a filter can pull pixels in from outside the clip.
            func renderLayer(_ list: DisplayList, state: State, margin: Double) throws(RenderingError) -> (Pixel.Surface, Pixel.Region)? {
                guard let bounds = DisplayListTraversal.deviceBounds(of: list, transform: state.transform, margin: margin) else { return nil }
                let wanted = Pixel.Region(
                    minX: Int(max(-1e9, bounds.minX.rounded(.down))), minY: Int(max(-1e9, bounds.minY.rounded(.down))),
                    maxX: Int(min(1e9, bounds.maxX.rounded(.up))), maxY: Int(min(1e9, bounds.maxY.rounded(.up)))
                )
                guard var area = wanted.intersection(region) else { return nil }
                if margin == 0 {
                    guard let visible = area.intersection(state.clip.region) else { return nil }
                    area = visible
                }
                let side = DisplayListTraversal.maximumGroupSide
                guard area.width <= side, area.height <= side else {
                    throw .surfaceTooLarge(width: area.width, height: area.height)
                }
                guard let layer = Pixel.Surface(width: area.width, height: area.height) else { return nil }
                var inner = Engine(target: layer, origin: (area.minX, area.minY), rootWidth: rootWidth, rootHeight: rootHeight)
                var innerState = state
                innerState.clip = Software.Clip(region: area)
                innerState.opacity = 1
                innerState.blendMode = .normal
                try inner.draw(list, innerState)
                return (inner.target, area)
            }

            /// Composites a layer's pixels onto the target.
            mutating func composite(_ layer: Pixel.Surface, at area: Pixel.Region, clip: Software.Clip, opacity: Double, blendMode: GraphicsContext.BlendMode) {
                guard let visible = area.intersection(clip.region)?.intersection(region) else { return }
                for y in visible.minY..<visible.maxY {
                    for x in visible.minX..<visible.maxX {
                        guard let p = layer.pixel(x: x - area.minX, y: y - area.minY), p.alpha > 0 else { continue }
                        let c = clip.coverage(x: x, y: y)
                        guard c > 0 else { continue }
                        let premultiplied = Software.Composition.load(p, format: layer.format)
                        let a = premultiplied.w
                        let source = SIMD4(premultiplied.x / a, premultiplied.y / a, premultiplied.z / a, a * opacity)
                        Software.Composition.composite(source: source, coverage: Double(c) / 255, blendMode: blendMode,
                                                      into: &target, x: x - origin.x, y: y - origin.y)
                    }
                }
            }
        }
    }
}
