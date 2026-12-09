//
// Software+Blend.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import Foundation

extension Software {

    /// The per-channel and whole-pixel blend functions of the W3C Compositing and Blending model.
    enum Blend {

        /// The blend function of one channel for the separable modes. Colors are straight (not premultiplied), in linear space.
        static func channel(_ mode: GraphicsContext.BlendMode, backdrop: Double, source: Double) -> Double {
            switch mode {
            case .multiply: return backdrop * source
            case .screen: return backdrop + source - backdrop * source
            case .overlay: return channel(.hardLight, backdrop: source, source: backdrop)
            case .darken: return min(backdrop, source)
            case .lighten: return max(backdrop, source)
            case .colorDodge: return backdrop == 0 ? 0 : (source >= 1 ? 1 : min(1, backdrop / (1 - source)))
            case .colorBurn: return backdrop >= 1 ? 1 : (source <= 0 ? 0 : 1 - min(1, (1 - backdrop) / source))
            case .softLight:
                if source <= 0.5 { return backdrop - (1 - 2 * source) * backdrop * (1 - backdrop) }
                let curve = backdrop <= 0.25 ? ((16 * backdrop - 12) * backdrop + 4) * backdrop : backdrop.squareRoot()
                return backdrop + (2 * source - 1) * (curve - backdrop)
            case .hardLight:
                return source <= 0.5 ? backdrop * 2 * source : backdrop + (2 * source - 1) - backdrop * (2 * source - 1)
            case .difference: return abs(backdrop - source)
            case .exclusion: return backdrop + source - 2 * backdrop * source
            case .plusDarker: return max(0, backdrop + source - 1)
            case .plusLighter: return min(1, backdrop + source)
            default: return source
            }
        }

        /// The blended color of the non-separable modes, or `nil` for any other mode.
        static func nonSeparable(_ mode: GraphicsContext.BlendMode, backdrop: SIMD3<Double>, source: SIMD3<Double>) -> SIMD3<Double>? {
            switch mode {
            case .hue: return setLuminosity(setSaturation(source, to: saturation(backdrop)), to: luminosity(backdrop))
            case .saturation: return setLuminosity(setSaturation(backdrop, to: saturation(source)), to: luminosity(backdrop))
            case .color: return setLuminosity(source, to: luminosity(backdrop))
            case .luminosity: return setLuminosity(backdrop, to: luminosity(source))
            default: return nil
            }
        }

        static func luminosity(_ c: SIMD3<Double>) -> Double { 0.3 * c.x + 0.59 * c.y + 0.11 * c.z }
        static func saturation(_ c: SIMD3<Double>) -> Double { max(c.x, c.y, c.z) - min(c.x, c.y, c.z) }

        static func clip(_ c: SIMD3<Double>) -> SIMD3<Double> {
            let l = luminosity(c), lo = min(c.x, c.y, c.z), hi = max(c.x, c.y, c.z)
            var r = c
            if lo < 0 { r = SIMD3(repeating: l) + (r - l) * (l / (l - lo)) }
            if hi > 1 { r = SIMD3(repeating: l) + (r - l) * ((1 - l) / (hi - l)) }
            return r
        }

        static func setLuminosity(_ c: SIMD3<Double>, to level: Double) -> SIMD3<Double> {
            clip(c + (level - luminosity(c)))
        }

        static func setSaturation(_ c: SIMD3<Double>, to level: Double) -> SIMD3<Double> {
            let lo = min(c.x, c.y, c.z), hi = max(c.x, c.y, c.z)
            guard hi > lo else { return .zero }
            return (c - lo) * (level / (hi - lo))
        }

        /// Composites a source over a backdrop.
        ///
        /// - Parameters:
        ///   - source: Straight linear color and its alpha.
        ///   - destination: Premultiplied linear color and its alpha.
        /// - Returns: The premultiplied linear color and alpha of the result, before coverage is applied.
        static func compose(
            _ mode: GraphicsContext.BlendMode,
            source: SIMD4<Double>,
            destination: SIMD4<Double>
        ) -> SIMD4<Double> {
            let sa = source.w, da = destination.w
            let sc = SIMD3(source.x, source.y, source.z)
            let sp = sc * sa
            let dp = SIMD3(destination.x, destination.y, destination.z)
            func out(_ c: SIMD3<Double>, _ a: Double) -> SIMD4<Double> { SIMD4(c.x, c.y, c.z, a) }
            switch mode {
            case .clear: return .zero
            case .copy: return out(sp, sa)
            case .sourceIn: return out(sp * da, sa * da)
            case .sourceOut: return out(sp * (1 - da), sa * (1 - da))
            case .sourceAtop: return out(sp * da + dp * (1 - sa), da)
            case .destinationOver: return out(dp + sp * (1 - da), da + sa * (1 - da))
            case .destinationIn: return out(dp * sa, da * sa)
            case .destinationOut: return out(dp * (1 - sa), da * (1 - sa))
            case .destinationAtop: return out(dp * sa + sp * (1 - da), sa)
            case .xor: return out(sp * (1 - da) + dp * (1 - sa), sa * (1 - da) + da * (1 - sa))
            case .normal: return out(sp + dp * (1 - sa), sa + da * (1 - sa))
            default:
                let backdrop = da == 0 ? SIMD3<Double>.zero : dp / da
                let blended = nonSeparable(mode, backdrop: backdrop, source: sc)
                    ?? SIMD3(channel(mode, backdrop: backdrop.x, source: sc.x),
                             channel(mode, backdrop: backdrop.y, source: sc.y),
                             channel(mode, backdrop: backdrop.z, source: sc.z))
                let color = dp * (1 - sa) + sp * (1 - da) + blended * (sa * da)
                return out(color, sa + da - sa * da)
            }
        }
    }
}
