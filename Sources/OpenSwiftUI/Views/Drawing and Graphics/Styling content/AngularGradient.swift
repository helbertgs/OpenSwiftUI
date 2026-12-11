//
// AngularGradient.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

/// An angular gradient.
///
/// An angular gradient is also known as a "conic" gradient. This gradient applies the color function as the angle changes, relative to a center point and defined start and end angles. If `endAngle - startAngle > 2π`, the gradient only draws the last complete turn. If `endAngle - startAngle < 2π`, the gradient fills the missing area with the colors defined by gradient locations one and zero, transitioning between the two halfway across the missing area.
public struct AngularGradient: ShapeStyle, Sendable {
    /// The gradient to use for filling the shape, providing the colors and their relative stop locations.
    public let gradient: Gradient

    /// The center of the gradient, in unit space.
    public let center: UnitPoint

    /// How the gradient is drawn: between two angles, or as a full turn from one angle.
    enum Style: Equatable, Hashable, Sendable {
        case range(start: Angle2D, end: Angle2D)
        case conic(angle: Angle2D)
    }

    let style: Style

    /// Creates an angular gradient between two angles.
    public init(
        gradient: Gradient, center: UnitPoint, startAngle: Angle2D = .zero, endAngle: Angle2D = .zero,
    ) {
        self.gradient = gradient
        self.center = center
        style = .range(start: startAngle, end: endAngle)
    }

    /// Creates an angular gradient from a collection of colors between two angles.
    public init(colors: [Color], center: UnitPoint, startAngle: Angle2D, endAngle: Angle2D) {
        self.init(
            gradient: Gradient(colors: colors), center: center, startAngle: startAngle, endAngle: endAngle,
        )
    }

    /// Creates an angular gradient from a collection of color stops between two angles.
    public init(stops: [Gradient.Stop], center: UnitPoint, startAngle: Angle2D, endAngle: Angle2D) {
        self.init(
            gradient: Gradient(stops: stops), center: center, startAngle: startAngle, endAngle: endAngle,
        )
    }

    /// Creates a conic gradient that completes a full turn, starting at `angle`.
    public init(gradient: Gradient, center: UnitPoint, angle: Angle2D = .zero) {
        self.gradient = gradient
        self.center = center
        style = .conic(angle: angle)
    }

    /// Creates a conic gradient from a collection of colors.
    public init(colors: [Color], center: UnitPoint, angle: Angle2D = .zero) {
        self.init(gradient: Gradient(colors: colors), center: center, angle: angle)
    }

    /// Creates a conic gradient from a collection of color stops.
    public init(stops: [Gradient.Stop], center: UnitPoint, angle: Angle2D = .zero) {
        self.init(gradient: Gradient(stops: stops), center: center, angle: angle)
    }

    /// An angular gradient whose colors are concrete and whose center still depends on the bounds.
    public struct Resolved: ShapeStyle, Equatable, Hashable, Sendable {
        public typealias Resolved = AngularGradient.Resolved

        let gradient: ResolvedGradient
        let center: UnitPoint
        let style: AngularGradient.Style

        public func resolve(in _: EnvironmentValues) -> AngularGradient.Resolved {
            self
        }
    }

    public func resolve(in environment: EnvironmentValues) -> AngularGradient.Resolved {
        Resolved(gradient: ResolvedGradient(gradient, in: environment), center: center, style: style)
    }
}

extension AngularGradient: View {
    /// The gradient is shown by filling a rectangle with it. This is a compile-only stub until the view graph renders (F9).
    public var body: _ShapeView<Rectangle, AngularGradient> {
        Rectangle().fill(self)
    }
}

extension AngularGradient.Resolved: ResolvedShadingConvertible {
    func resolvedShading(in bounds: Rect3D) -> GraphicsContext.ResolvedShading {
        switch style {
        case let .range(start, end):
            .gradient(gradient, .angular(center.point(in: bounds), start, end), [])
        case let .conic(angle):
            .gradient(gradient, .conic(center.point(in: bounds), angle.radians), [])
        }
    }
}

public extension ShapeStyle where Self == AngularGradient {
    /// An angular gradient defined by a collection of colors.
    static func angularGradient(
        colors: [Color], center: UnitPoint, startAngle: Angle2D, endAngle: Angle2D,
    ) -> AngularGradient {
        AngularGradient(colors: colors, center: center, startAngle: startAngle, endAngle: endAngle)
    }

    /// An angular gradient defined by a collection of color stops.
    static func angularGradient(
        stops: [Gradient.Stop], center: UnitPoint, startAngle: Angle2D, endAngle: Angle2D,
    ) -> AngularGradient {
        AngularGradient(stops: stops, center: center, startAngle: startAngle, endAngle: endAngle)
    }

    /// An angular gradient defined by a base gradient.
    static func angularGradient(
        _ gradient: Gradient, center: UnitPoint, startAngle: Angle2D, endAngle: Angle2D,
    ) -> AngularGradient {
        AngularGradient(gradient: gradient, center: center, startAngle: startAngle, endAngle: endAngle)
    }

    /// A conic gradient defined by a collection of colors.
    static func conicGradient(colors: [Color], center: UnitPoint, angle: Angle2D = .zero)
        -> AngularGradient
    {
        AngularGradient(colors: colors, center: center, angle: angle)
    }

    /// A conic gradient defined by a collection of color stops.
    static func conicGradient(
        stops: [Gradient.Stop], center: UnitPoint, angle: Angle2D = .zero,
    ) -> AngularGradient {
        AngularGradient(stops: stops, center: center, angle: angle)
    }

    /// A conic gradient defined by a base gradient.
    static func conicGradient(_ gradient: Gradient, center: UnitPoint, angle: Angle2D = .zero)
        -> AngularGradient
    {
        AngularGradient(gradient: gradient, center: center, angle: angle)
    }
}
