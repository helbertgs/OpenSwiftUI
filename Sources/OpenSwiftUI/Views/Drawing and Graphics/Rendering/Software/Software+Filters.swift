//
// Software+Filters.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import Foundation
import OpenSpatial

extension Software {

    /// Geometry that the blur and shadow filters share.
    enum Filters {
        /// How far a filter can spread pixels beyond the content, in device pixels.
        static func expansion(of filter: GraphicsContext.Filter, transform: AffineTransform3D) -> Double {
            let scale = max(1e-6, max((transform.components2D.a * transform.components2D.a + transform.components2D.b * transform.components2D.b).squareRoot(),
                                      (transform.components2D.c * transform.components2D.c + transform.components2D.d * transform.components2D.d).squareRoot()))
            switch filter.kind {
            case .blur(let radius, _): return (3 * max(0, radius) * scale).rounded(.up) + 1
            case .shadow(_, let radius, let x, let y, _, _): return (3 * max(0, radius) * scale + max(abs(x), abs(y)) * scale).rounded(.up) + 1
            default: return 0
            }
        }

        /// The Gaussian standard deviation, in device pixels, for a blur radius in points.
        ///
        /// σ is half the radius, a common convention that makes the visible fall-off about as wide as the radius.
        static func sigma(radius: Double, transform: AffineTransform3D) -> Double {
            guard radius.isFinite, radius > 0 else { return 0 }
            let t = transform.components2D
            let scale = max((t.a * t.a + t.b * t.b).squareRoot(), (t.c * t.c + t.d * t.d).squareRoot())
            return radius / 2 * scale
        }

        /// The normalized kernel of half-width `ceil(3σ)`.
        static func kernel(sigma: Double) -> [Double] {
            let half = Int((3 * sigma).rounded(.up))
            var weights = (-half...half).map { exp(-Double($0 * $0) / (2 * sigma * sigma)) }
            let sum = weights.reduce(0, +)
            for i in weights.indices { weights[i] /= sum }
            return weights
        }

        /// Blurs interleaved values (`channels` per pixel) with a separable Gaussian. Outside the image counts as zero.
        static func gaussianBlur(_ values: inout [Double], width: Int, height: Int, channels: Int, sigma: Double) {
            guard sigma > 0, width > 0, height > 0 else { return }
            let weights = kernel(sigma: sigma)
            let half = weights.count / 2
            var temp = [Double](repeating: 0, count: values.count)
            for y in 0..<height {
                for x in 0..<width {
                    for c in 0..<channels {
                        var sum = 0.0
                        for k in -half...half {
                            let sx = x + k
                            guard sx >= 0, sx < width else { continue }
                            sum += values[(y * width + sx) * channels + c] * weights[k + half]
                        }
                        temp[(y * width + x) * channels + c] = sum
                    }
                }
            }
            for y in 0..<height {
                for x in 0..<width {
                    for c in 0..<channels {
                        var sum = 0.0
                        for k in -half...half {
                            let sy = y + k
                            guard sy >= 0, sy < height else { continue }
                            sum += temp[(sy * width + x) * channels + c] * weights[k + half]
                        }
                        values[(y * width + x) * channels + c] = sum
                    }
                }
            }
        }

        /// Blurs a premultiplied RGBA surface in linear light.
        static func blur(_ surface: inout Pixel.Surface, sigma: Double) {
            var values = [Double](repeating: 0, count: surface.width * surface.height * 4)
            for y in 0..<surface.height {
                for x in 0..<surface.width {
                    let c = Software.Composition.load(surface.pixel(x: x, y: y)!, format: surface.format)
                    let o = (y * surface.width + x) * 4
                    values[o] = c.x; values[o + 1] = c.y; values[o + 2] = c.z; values[o + 3] = c.w
                }
            }
            gaussianBlur(&values, width: surface.width, height: surface.height, channels: 4, sigma: sigma)
            for y in 0..<surface.height {
                for x in 0..<surface.width {
                    let o = (y * surface.width + x) * 4
                    surface.setPixel(Software.Composition.store(SIMD4(values[o], values[o + 1], values[o + 2], values[o + 3]), format: surface.format), x: x, y: y)
                }
            }
        }

        /// The shadow of a layer: its alpha, blurred, moved by `(dx, dy)` pixels and tinted.
        static func shadowLayer(of layer: Pixel.Surface, color: Color.Resolved, sigma: Double, dx: Int, dy: Int) -> Pixel.Surface {
            let w = layer.width, h = layer.height
            var alpha = [Double](repeating: 0, count: w * h)
            for y in 0..<h { for x in 0..<w { alpha[y * w + x] = Double(layer.pixel(x: x, y: y)!.alpha) / 255 } }
            gaussianBlur(&alpha, width: w, height: h, channels: 1, sigma: sigma)
            var shadow = Pixel.Surface(width: w, height: h)!
            for y in 0..<h {
                for x in 0..<w {
                    let sx = x - dx, sy = y - dy
                    guard sx >= 0, sx < w, sy >= 0, sy < h else { continue }
                    let a = alpha[sy * w + sx] * color.opacity
                    guard a > 0 else { continue }
                    shadow.setPixel(Software.Composition.store(SIMD4(color.linearRed * a, color.linearGreen * a, color.linearBlue * a, a), format: .rgba8Premultiplied), x: x, y: y)
                }
            }
            return shadow
        }
    }
}
