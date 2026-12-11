//
// EllipticalGradient.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

/// A radial gradient that draws an ellipse.
///
/// The gradient maps its coordinate space to the unit space square in which its center and radii are defined, then stretches that square to fill its bounding rectangle, possibly also stretching the circular gradient to have elliptical contours.
@frozen
public struct EllipticalGradient: ShapeStyle, Sendable {
    /// The gradient to use for filling the shape, providing the colors and their relative stop locations.
    public let gradient: Gradient

    /// The center of the ellipse, in unit space.
    public let center: UnitPoint

    /// The start radius of the gradient, as a fraction of the bounds.
    public let startRadiusFraction: Double

    /// The end radius of the gradient, as a fraction of the bounds.
    public let endRadiusFraction: Double

    /// Creates an elliptical gradient from a base gradient.
    public init(
        gradient: Gradient, center: UnitPoint = .center, startRadiusFraction: Double = 0,
        endRadiusFraction: Double = 0.5,
    ) {
        self.gradient = gradient
        self.center = center
        self.startRadiusFraction = startRadiusFraction
        self.endRadiusFraction = endRadiusFraction
    }

    /// Creates an elliptical gradient from a collection of colors.
    public init(
        colors: [Color], center: UnitPoint = .center, startRadiusFraction: Double = 0,
        endRadiusFraction: Double = 0.5,
    ) {
        self.init(
            gradient: Gradient(colors: colors), center: center, startRadiusFraction: startRadiusFraction,
            endRadiusFraction: endRadiusFraction,
        )
    }

    /// Creates an elliptical gradient from a collection of color stops.
    public init(
        stops: [Gradient.Stop], center: UnitPoint = .center, startRadiusFraction: Double = 0,
        endRadiusFraction: Double = 0.5,
    ) {
        self.init(
            gradient: Gradient(stops: stops), center: center, startRadiusFraction: startRadiusFraction,
            endRadiusFraction: endRadiusFraction,
        )
    }

    /// An elliptical gradient whose colors are concrete and whose geometry still depends on the bounds.
    public struct Resolved: ShapeStyle, Equatable, Hashable, Sendable {
        public typealias Resolved = EllipticalGradient.Resolved

        let gradient: ResolvedGradient
        let center: UnitPoint
        let startRadiusFraction: Double
        let endRadiusFraction: Double

        public func resolve(in _: EnvironmentValues) -> EllipticalGradient.Resolved {
            self
        }
    }

    public func resolve(in environment: EnvironmentValues) -> EllipticalGradient.Resolved {
        Resolved(
            gradient: ResolvedGradient(gradient, in: environment), center: center,
            startRadiusFraction: startRadiusFraction, endRadiusFraction: endRadiusFraction,
        )
    }
}

extension EllipticalGradient: View {
    /// The gradient is shown by filling a rectangle with it. This is a compile-only stub until the view graph renders (F9).
    public var body: _ShapeView<Rectangle, EllipticalGradient> {
        Rectangle().fill(self)
    }
}

extension EllipticalGradient.Resolved: ResolvedShadingConvertible {
    func resolvedShading(in bounds: Rect3D) -> GraphicsContext.ResolvedShading {
        .gradient(gradient, .elliptical(bounds, startRadiusFraction, endRadiusFraction), [])
    }
}

public extension ShapeStyle where Self == EllipticalGradient {
    /// An elliptical gradient defined by a collection of colors.
    static func ellipticalGradient(
        colors: [Color], center: UnitPoint = .center, startRadiusFraction: Double = 0,
        endRadiusFraction: Double = 0.5,
    ) -> EllipticalGradient {
        EllipticalGradient(
            colors: colors, center: center, startRadiusFraction: startRadiusFraction,
            endRadiusFraction: endRadiusFraction,
        )
    }

    /// An elliptical gradient defined by a collection of color stops.
    static func ellipticalGradient(
        stops: [Gradient.Stop], center: UnitPoint = .center, startRadiusFraction: Double = 0,
        endRadiusFraction: Double = 0.5,
    ) -> EllipticalGradient {
        EllipticalGradient(
            stops: stops, center: center, startRadiusFraction: startRadiusFraction,
            endRadiusFraction: endRadiusFraction,
        )
    }

    /// An elliptical gradient defined by a base gradient.
    static func ellipticalGradient(
        _ gradient: Gradient, center: UnitPoint = .center, startRadiusFraction: Double = 0,
        endRadiusFraction: Double = 0.5,
    ) -> EllipticalGradient {
        EllipticalGradient(
            gradient: gradient, center: center, startRadiusFraction: startRadiusFraction,
            endRadiusFraction: endRadiusFraction,
        )
    }
}
