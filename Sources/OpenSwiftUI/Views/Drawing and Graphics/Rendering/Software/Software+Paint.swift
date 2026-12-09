//
// Software+Paint.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import Foundation
import OpenSpatial

extension Software {

    /// What fills the covered pixels: one color, or a gradient evaluated per pixel.
    struct Paint {

        /// The kinds of paint.
        indirect enum Kind {
            case image(Software.ImageSampler)
            case solid(SIMD4<Double>)
            case gradient(ResolvedGradient, GraphicsContext.GradientGeometry, ResolvedGradient.Spread, inverse: AffineTransform3D)
        }

        var kind: Kind

        init(kind: Kind) { self.kind = kind }

        /// A paint of one straight linear color with alpha.
        init(color: Color.Resolved) {
            kind = .solid(SIMD4(color.linearRed, color.linearGreen, color.linearBlue, color.opacity))
        }

        /// The paint for a shading drawn under `transform`, or `nil` when the transform cannot be inverted.
        ///
        /// - Throws: `unsupported` for shaders and backdrops.
        init?(_ shading: GraphicsContext.ResolvedShading, transform: AffineTransform3D) throws(RenderingError) {
            switch shading {
            case .color(let c): self.init(color: c)
            case .levels(let levels):
                guard let first = levels.first else { self.init(color: Color.Resolved(red: 0, green: 0, blue: 0, opacity: 0)); return }
                guard let paint = try Software.Paint(first, transform: transform) else { return nil }
                self = paint
            case .gradient(let gradient, let geometry, let options):
                guard Self.isDrawable(geometry), let inverse = transform.inverted() else { return nil }
                self.init(kind: .gradient(gradient, geometry, ResolvedGradient.Spread(options: options), inverse: inverse))
            case .tiledImage(let image, let origin, let sourceRect, let scale):
                guard let inverse = transform.inverted() else { return nil }
                let w = Double(image.width), h = Double(image.height)
                let x = Int((sourceRect.minX * w).rounded(.down)), y = Int((sourceRect.minY * h).rounded(.down))
                let tile = Software.ImageSampler.Tile(
                    origin: origin,
                    x: min(max(x, 0), image.width - 1), y: min(max(y, 0), image.height - 1),
                    width: max(1, min(Int((sourceRect.size.width * w).rounded()), image.width - min(max(x, 0), image.width - 1))),
                    height: max(1, min(Int((sourceRect.size.height * h).rounded()), image.height - min(max(y, 0), image.height - 1))),
                    pointsPerPixel: scale / max(image.scale, 1e-9)
                )
                self.init(kind: .image(Software.ImageSampler(image: image, drawing: ImageDrawing(destination: .zero, interpolation: .none), inverse: inverse, tint: nil, tile: tile)))
            case .shader: throw .unsupported("shader")
            case .backdrop: throw .unsupported("backdrop shading")
            }
        }

        /// Whether the geometry can paint anything: equal axial points and negative or non-finite radii draw nothing.
        static func isDrawable(_ geometry: GraphicsContext.GradientGeometry) -> Bool {
            func ok(_ values: Double...) -> Bool { values.allSatisfy { $0.isFinite } }
            func point(_ p: Point3D) -> Bool { ok(p.x, p.y) }
            switch geometry {
            case .axial(let a, let b): return point(a) && point(b) && (a.x != b.x || a.y != b.y)
            case .radial(let c, let r0, let r1): return point(c) && ok(r0, r1) && r0 >= 0 && r1 >= 0
            case .radial2(let c0, let r0, let c1, let r1): return point(c0) && point(c1) && ok(r0, r1) && r0 >= 0 && r1 >= 0
            case .conic(let c, let a): return point(c) && ok(a)
            case .angular(let c, let a, let b): return point(c) && ok(a.radians, b.radians)
            case .elliptical(let r, let a, let b): return ok(r.origin.x, r.origin.y, r.size.width, r.size.height, a, b)
            }
        }

        /// Whether every pixel has the same color.
        var solid: SIMD4<Double>? {
            if case .solid(let c) = kind { return c }
            return nil
        }

        /// The straight linear color and alpha at the center of a device pixel.
        func color(x: Int, y: Int) -> SIMD4<Double> {
            switch kind {
            case .solid(let c): return c
            case .image(let sampler): return sampler.color(x: x, y: y)
            case .gradient(let gradient, let geometry, let spread, let inverse):
                let p = inverse.apply(to: Point3D(x: Double(x) + 0.5, y: Double(y) + 0.5))
                let t = Self.parameter(of: p, in: geometry)
                let c = gradient.color(at: t, spread: spread)
                let a = c.opacity
                guard a > 0 else { return .zero }
                return SIMD4(c.linearRed / a, c.linearGreen / a, c.linearBlue / a, a)
            }
        }

        /// The gradient parameter at a point in the gradient's space. It is not yet spread.
        static func parameter(of p: Point3D, in geometry: GraphicsContext.GradientGeometry) -> Double {
            switch geometry {
            case .axial(let a, let b):
                let dx = b.x - a.x, dy = b.y - a.y
                let l = dx * dx + dy * dy
                return l > 0 ? ((p.x - a.x) * dx + (p.y - a.y) * dy) / l : 0
            case .radial(let c, let r0, let r1):
                let d = ((p.x - c.x) * (p.x - c.x) + (p.y - c.y) * (p.y - c.y)).squareRoot()
                return r1 != r0 ? (d - r0) / (r1 - r0) : (d < r0 ? 0 : 1)
            case .radial2(let c0, let r0, let c1, let r1):
                return twoPoint(p, c0, r0, c1, r1)
            case .conic(let c, let start):
                return fraction(of: atan2(p.y - c.y, p.x - c.x) - start)
            case .angular(let c, let start, let end):
                let span = end.radians - start.radians
                let angle = atan2(p.y - c.y, p.x - c.x) - start.radians
                guard abs(span) > 1e-12 else { return 0 }
                return fraction(of: angle) * 2 * .pi / span
            case .elliptical(let rect, let start, let end):
                let w = max(rect.size.width, 1e-12), h = max(rect.size.height, 1e-12)
                let dx = (p.x - rect.midX) / w, dy = (p.y - rect.midY) / h
                let d = (dx * dx + dy * dy).squareRoot()
                return end != start ? (d - start) / (end - start) : (d < start ? 0 : 1)
            }
        }

        /// An angle as a fraction of a full turn in `0..<1`.
        private static func fraction(of angle: Double) -> Double {
            let turns = angle / (2 * .pi)
            return turns - turns.rounded(.down)
        }

        /// The parameter of a two-circle (conical) gradient: the largest `s` with a non-negative radius whose circle passes through `p`.
        private static func twoPoint(_ p: Point3D, _ c0: Point3D, _ r0: Double, _ c1: Point3D, _ r1: Double) -> Double {
            let cdx = c1.x - c0.x, cdy = c1.y - c0.y, dr = r1 - r0
            let pdx = p.x - c0.x, pdy = p.y - c0.y
            let a = cdx * cdx + cdy * cdy - dr * dr
            let b = pdx * cdx + pdy * cdy + r0 * dr
            let c = pdx * pdx + pdy * pdy - r0 * r0
            if abs(a) < 1e-12 {
                guard abs(b) > 1e-12 else { return 0 }
                return c / (2 * b)
            }
            let disc = b * b - a * c
            guard disc >= 0 else { return 0 }
            let root = disc.squareRoot()
            let s1 = (b + root) / a, s2 = (b - root) / a
            let hi = max(s1, s2), lo = min(s1, s2)
            if r0 + hi * dr >= 0 { return hi }
            if r0 + lo * dr >= 0 { return lo }
            return 0
        }
    }
}
