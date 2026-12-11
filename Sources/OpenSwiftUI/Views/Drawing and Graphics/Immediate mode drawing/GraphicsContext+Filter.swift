//
// GraphicsContext+Filter.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Jan 02, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

public extension GraphicsContext {
    /// A filter that you can apply to drawing operations.
    ///
    /// Only ``shadow(color:radius:x:y:blendMode:options:)`` and ``blur(radius:options:)`` are rendered. The other filters are recorded, and a backend reports them as unsupported.
    struct Filter: Equatable, Sendable {
        /// What the filter does. Backends switch over this.
        enum Kind: Equatable, Sendable {
            case shadow(
                color: Color, radius: Double, x: Double, y: Double, blendMode: GraphicsContext.BlendMode,
                options: GraphicsContext.ShadowOptions,
            )
            case blur(radius: Double, options: GraphicsContext.BlurOptions)
            case colorMultiply(Color)
            case hueRotation(Angle2D)
            case saturation(Double)
            case brightness(Double)
            case contrast(Double)
            case grayscale(Double)
            case colorInvert
        }

        /// The filter's description.
        var kind: Kind

        /// The options given to `addFilter(_:options:)`.
        var filterOptions: GraphicsContext.FilterOptions = []

        init(_ kind: Kind) {
            self.kind = kind
        }

        /// Returns a filter that draws a shadow behind the content.
        public static func shadow(
            color: Color = Color(.sRGBLinear, white: 0, opacity: 0.33),
            radius: Double,
            x: Double = 0,
            y: Double = 0,
            blendMode: GraphicsContext.BlendMode = .normal,
            options: GraphicsContext.ShadowOptions = ShadowOptions(),
        ) -> GraphicsContext.Filter {
            Filter(
                .shadow(color: color, radius: radius, x: x, y: y, blendMode: blendMode, options: options),
            )
        }

        /// Returns a filter that blurs the content.
        public static func blur(radius: Double, options: GraphicsContext.BlurOptions = BlurOptions())
            -> GraphicsContext.Filter
        {
            Filter(.blur(radius: radius, options: options))
        }

        /// Returns a filter that multiplies the content by a color.
        public static func colorMultiply(_ color: Color) -> GraphicsContext.Filter {
            Filter(.colorMultiply(color))
        }

        /// Returns a filter that rotates the hue of the content.
        public static func hueRotation(_ angle: Angle2D) -> GraphicsContext.Filter {
            Filter(.hueRotation(angle))
        }

        /// Returns a filter that adjusts the saturation of the content.
        public static func saturation(_ amount: Double) -> GraphicsContext.Filter {
            Filter(.saturation(amount))
        }

        /// Returns a filter that adjusts the brightness of the content.
        public static func brightness(_ amount: Double) -> GraphicsContext.Filter {
            Filter(.brightness(amount))
        }

        /// Returns a filter that adjusts the contrast of the content.
        public static func contrast(_ amount: Double) -> GraphicsContext.Filter {
            Filter(.contrast(amount))
        }

        /// Returns a filter that desaturates the content.
        public static func grayscale(_ amount: Double) -> GraphicsContext.Filter {
            Filter(.grayscale(amount))
        }

        /// Returns a filter that inverts the colors of the content.
        public static var colorInvert: GraphicsContext.Filter { Filter(.colorInvert) }

        /// Whether every number in the filter is finite.
        var isFinite: Bool {
            switch kind {
            case let .shadow(_, radius, x, y, _, _): radius.isFinite && x.isFinite && y.isFinite
            case let .blur(radius, _): radius.isFinite
            case let .hueRotation(angle): angle.radians.isFinite
            case let .saturation(v), let .brightness(v), let .contrast(v), let .grayscale(v): v.isFinite
            case .colorMultiply, .colorInvert: true
            }
        }
    }
}
