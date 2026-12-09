//
// Software+ImageSampler.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import Foundation
import OpenSpatial

extension Software {

    /// Reads colors from a `GraphicsImage` for the pixels of an image draw.
    struct ImageSampler {

        var image: GraphicsImage
        var drawing: ImageDrawing
        /// Maps device pixels back to the item's local space.
        var inverse: AffineTransform3D
        /// The color of a template image, evaluated per pixel.
        var tint: Software.Paint?
        /// When set, the image repeats from this tile instead of filling `drawing.destination`.
        var tile: Tile?

        /// A repeating sub-rectangle of the image.
        struct Tile {
            /// The top-left corner of one tile, in local space.
            var origin: Point3D
            /// The part of the image that repeats, in source pixels.
            var x: Int, y: Int, width: Int, height: Int
            /// Points per source pixel.
            var pointsPerPixel: Double
        }

        /// The straight linear color and alpha at the center of a device pixel.
        func color(x: Int, y: Int) -> SIMD4<Double> {
            let p = inverse.apply(to: Point3D(x: Double(x) + 0.5, y: Double(y) + 0.5))
            let premultiplied: SIMD4<Double>
            if let tile {
                let u = (p.x - tile.origin.x) / tile.pointsPerPixel, v = (p.y - tile.origin.y) / tile.pointsPerPixel
                premultiplied = sample(u, v, wrapping: true, region: (tile.x, tile.y, tile.width, tile.height))
            } else {
                let (sx, sy) = sourceCoordinates(of: p)
                premultiplied = sample(sx, sy, wrapping: drawing.resizingMode == .tile)
            }
            let alpha = premultiplied.w
            guard alpha > 0 else { return .zero }
            if drawing.isTemplate, let tint {
                var c = tint.color(x: x, y: y)
                c.w *= alpha
                return c
            }
            return SIMD4(premultiplied.x / alpha, premultiplied.y / alpha, premultiplied.z / alpha, alpha)
        }

        // MARK: Mapping

        /// The position in source pixels (continuous, `0...width`) of a point in the destination.
        func sourceCoordinates(of p: Point3D) -> (Double, Double) {
            let d = drawing.destination
            let scale = max(image.scale, 1e-9)
            let w = Double(image.width), h = Double(image.height)
            switch drawing.resizingMode {
            case .tile:
                return ((p.x - d.minX) * scale, (p.y - d.minY) * scale)
            default:
                let insets = drawing.capInsets
                return (
                    Self.map(p.x, d.minX, d.maxX, Double(insets.leading), Double(insets.trailing), w, scale),
                    Self.map(p.y, d.minY, d.maxY, Double(insets.top), Double(insets.bottom), h, scale)
                )
            }
        }

        /// Nine-slice mapping along one axis. The ends keep their size; the middle stretches.
        static func map(_ v: Double, _ d0: Double, _ d1: Double, _ lo: Double, _ hi: Double, _ length: Double, _ scale: Double) -> Double {
            let capLo = min(max(0, lo) * scale, length), capHi = min(max(0, hi) * scale, length - min(max(0, lo) * scale, length))
            let innerStart = d0 + max(0, lo), innerEnd = d1 - max(0, hi)
            if v < innerStart { return max(0, min(capLo, (v - d0) * scale)) }
            if v > innerEnd { return length - max(0, min(capHi, (d1 - v) * scale)) }
            guard innerEnd > innerStart else { return capLo }
            return capLo + (v - innerStart) / (innerEnd - innerStart) * (length - capLo - capHi)
        }

        // MARK: Sampling

        /// The premultiplied linear color at a source position.
        func sample(_ sx: Double, _ sy: Double, wrapping: Bool, region: (x: Int, y: Int, width: Int, height: Int)? = nil) -> SIMD4<Double> {
            let r = region ?? (0, 0, image.width, image.height)
            let w = r.width, h = r.height
            guard w > 0, h > 0 else { return .zero }
            func fetch(_ ix: Int, _ iy: Int) -> SIMD4<Double> {
                let x = r.x + (wrapping ? ((ix % w) + w) % w : min(max(ix, 0), w - 1))
                let y = r.y + (wrapping ? ((iy % h) + h) % h : min(max(iy, 0), h - 1))
                return Software.Composition.load(image.pixel(x: x, y: y)!, format: image.pixelFormat)
            }
            switch drawing.interpolation {
            case .none:
                return fetch(Int(sx.rounded(.down)), Int(sy.rounded(.down)))
            default:
                let fx = sx - 0.5, fy = sy - 0.5
                let x0 = Int(fx.rounded(.down)), y0 = Int(fy.rounded(.down))
                let tx = fx - Double(x0), ty = fy - Double(y0)
                let a = fetch(x0, y0), b = fetch(x0 + 1, y0), c = fetch(x0, y0 + 1), d = fetch(x0 + 1, y0 + 1)
                return (a * (1 - tx) + b * tx) * (1 - ty) + (c * (1 - tx) + d * tx) * ty
            }
        }
    }
}
