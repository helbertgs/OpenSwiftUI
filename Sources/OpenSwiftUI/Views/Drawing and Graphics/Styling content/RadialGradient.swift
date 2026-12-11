//
// RadialGradient.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

/// A radial gradient.
///
/// The gradient applies the color function as the distance from a center point, scaled to fit within the defined start and end radii. The gradient maps the unit space center point into the bounding rectangle of each shape filled with the gradient.
@frozen
public struct RadialGradient: ShapeStyle, Sendable {
    /// The gradient to use for filling the shape, providing the colors and their relative stop locations.
    public let gradient: Gradient

    /// The center of the circle, in unit space.
    public let center: UnitPoint

    /// The radius at which the gradient starts, in points.
    public let startRadius: Double

    /// The radius at which the gradient ends, in points.
    public let endRadius: Double

    /// Creates a radial gradient from a base gradient.
    public init(gradient: Gradient, center: UnitPoint, startRadius: Double, endRadius: Double) {
        self.gradient = gradient
        self.center = center
        self.startRadius = startRadius
        self.endRadius = endRadius
    }

    /// Creates a radial gradient from a collection of colors.
    public init(colors: [Color], center: UnitPoint, startRadius: Double, endRadius: Double) {
        self.init(
            gradient: Gradient(colors: colors), center: center, startRadius: startRadius,
            endRadius: endRadius,
        )
    }

    /// Creates a radial gradient from a collection of color stops.
    public init(stops: [Gradient.Stop], center: UnitPoint, startRadius: Double, endRadius: Double) {
        self.init(
            gradient: Gradient(stops: stops), center: center, startRadius: startRadius,
            endRadius: endRadius,
        )
    }

    /// A radial gradient whose colors are concrete and whose center still depends on the bounds.
    public struct Resolved: ShapeStyle, Equatable, Hashable, Sendable {
        public typealias Resolved = RadialGradient.Resolved

        let gradient: ResolvedGradient
        let center: UnitPoint
        let startRadius: Double
        let endRadius: Double

        public func resolve(in _: EnvironmentValues) -> RadialGradient.Resolved {
            self
        }
    }

    public func resolve(in environment: EnvironmentValues) -> RadialGradient.Resolved {
        Resolved(
            gradient: ResolvedGradient(gradient, in: environment), center: center,
            startRadius: startRadius, endRadius: endRadius,
        )
    }
}

extension RadialGradient: View {
    /// The gradient is shown by filling a rectangle with it. This is a compile-only stub until the view graph renders (F9).
    public var body: _ShapeView<Rectangle, RadialGradient> {
        Rectangle().fill(self)
    }
}

extension RadialGradient.Resolved: ResolvedShadingConvertible {
    func resolvedShading(in bounds: Rect3D) -> GraphicsContext.ResolvedShading {
        .gradient(gradient, .radial(center.point(in: bounds), startRadius, endRadius), [])
    }
}

public extension ShapeStyle where Self == RadialGradient {
    /// A radial gradient defined by a collection of colors.
    static func radialGradient(
        colors: [Color], center: UnitPoint, startRadius: Double, endRadius: Double,
    ) -> RadialGradient {
        RadialGradient(colors: colors, center: center, startRadius: startRadius, endRadius: endRadius)
    }

    /// A radial gradient defined by a collection of color stops.
    static func radialGradient(
        stops: [Gradient.Stop], center: UnitPoint, startRadius: Double, endRadius: Double,
    ) -> RadialGradient {
        RadialGradient(stops: stops, center: center, startRadius: startRadius, endRadius: endRadius)
    }

    /// A radial gradient defined by a base gradient.
    static func radialGradient(
        _ gradient: Gradient, center: UnitPoint, startRadius: Double, endRadius: Double,
    ) -> RadialGradient {
        RadialGradient(
            gradient: gradient, center: center, startRadius: startRadius, endRadius: endRadius,
        )
    }
}
