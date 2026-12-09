//
// Software+Composition.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import Foundation

extension Software {

    /// Source-over composition in linear premultiplied space, with fast sRGB conversion.
    enum Composition {

        /// Linear value of each 8-bit sRGB code.
        static let decodeTable: [Double] = (0...255).map { SRGBTransfer.decode(Double($0) / 255) }

        /// The number of intervals of `encodeTable`.
        static let encodeIntervals = 4096

        /// sRGB code (as `0...1`) of `i / encodeIntervals` linear.
        static let encodeTable: [Double] = (0...encodeIntervals).map { SRGBTransfer.encode(Double($0) / Double(encodeIntervals)) }

        /// Encodes a linear value with the table, falling back to the exact function outside `0..<1`.
        static func encode(_ linear: Double) -> Double {
            guard linear > 0, linear < 1 else { return SRGBTransfer.encode(linear) }
            let position = linear * Double(encodeIntervals)
            let index = Int(position)
            let low = encodeTable[index]
            return low + (encodeTable[index + 1] - low) * (position - Double(index))
        }

        /// Encodes a linear value and multiplies by alpha. Values that land near a rounding boundary use the exact function.
        static func encodePremultiplied(_ linear: Double, alpha: Double) -> Double {
            let approximate = encode(linear) * alpha
            let scaled = approximate * 255
            guard scaled.isFinite, abs(scaled - scaled.rounded(.down) - 0.5) >= 0.02 else {
                return SRGBTransfer.encode(linear) * alpha
            }
            return approximate
        }

        static func byte(_ value: Double) -> UInt8 {
            value.isNaN ? 0 : UInt8((min(1, max(0, value)) * 255).rounded())
        }

        /// The premultiplied linear color and alpha stored at a pixel.
        static func load(_ pixel: Pixel, format: Pixel.Format) -> SIMD4<Double> {
            switch format {
            case .alpha8: return SIMD4(0, 0, 0, Double(pixel.alpha) / 255)
            case .gray8:
                let g = decodeTable[Int(pixel.red)]
                return SIMD4(g, g, g, 1)
            case .rgba8Premultiplied:
                let alpha = Double(pixel.alpha) / 255
                if pixel.alpha == 255 {
                    return SIMD4(decodeTable[Int(pixel.red)], decodeTable[Int(pixel.green)], decodeTable[Int(pixel.blue)], 1)
                }
                guard pixel.alpha > 0 else { return .zero }
                func unpack(_ v: UInt8) -> Double { SRGBTransfer.decode(min(1, Double(v) / 255 / alpha)) * alpha }
                return SIMD4(unpack(pixel.red), unpack(pixel.green), unpack(pixel.blue), alpha)
            }
        }

        /// The stored pixel for a premultiplied linear color and alpha.
        static func store(_ color: SIMD4<Double>, format: Pixel.Format) -> Pixel {
            let alpha = min(1, max(0, color.w))
            switch format {
            case .alpha8: return Pixel(red: 0, green: 0, blue: 0, alpha: byte(alpha))
            case .gray8:
                let luma = (0.2126 * color.x + 0.7152 * color.y + 0.0722 * color.z)
                let g = byte(SRGBTransfer.encode(min(1, max(0, luma))))
                return Pixel(red: g, green: g, blue: g, alpha: 255)
            case .rgba8Premultiplied:
                guard alpha > 0 else { return Pixel(red: 0, green: 0, blue: 0, alpha: 0) }
                func pack(_ v: Double) -> UInt8 { byte(encodePremultiplied(min(1, max(0, v / alpha)), alpha: alpha)) }
                return Pixel(red: pack(color.x), green: pack(color.y), blue: pack(color.z), alpha: byte(alpha))
            }
        }

        /// Composites a straight linear source color (with alpha) at a pixel.
        ///
        /// `coverage` scales how much of the result replaces the destination.
        static func composite(
            source: SIMD4<Double>,
            coverage: Double,
            blendMode: GraphicsContext.BlendMode = .normal,
            into surface: inout Pixel.Surface,
            x: Int,
            y: Int
        ) {
            guard coverage > 0, let stored = surface.pixel(x: x, y: y) else { return }
            let destination = load(stored, format: surface.format)
            let composed = Software.Blend.compose(blendMode, source: source, destination: destination)
            let result = composed * coverage + destination * (1 - coverage)
            surface.setPixel(store(result, format: surface.format), x: x, y: y)
        }

        /// Composites a color given as `Color.Resolved` with an 8-bit coverage.
        static func composite(
            source: Color.Resolved,
            coverage: UInt8,
            blendMode: GraphicsContext.BlendMode = .normal,
            into surface: inout Pixel.Surface,
            x: Int,
            y: Int
        ) {
            composite(
                source: SIMD4(source.linearRed, source.linearGreen, source.linearBlue, source.opacity),
                coverage: Double(coverage) / 255,
                blendMode: blendMode,
                into: &surface, x: x, y: y
            )
        }
    }
}
