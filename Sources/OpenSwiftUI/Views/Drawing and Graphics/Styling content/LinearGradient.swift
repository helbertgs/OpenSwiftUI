//
// LinearGradient.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

/// A linear gradient.
///
/// The gradient applies the color function along an axis, as defined by its start and end points. The gradient maps the unit space points into the bounding rectangle of each shape filled with the gradient.
@frozen
public struct LinearGradient: ShapeStyle, Sendable {
    /// The gradient to use for filling the shape, providing the colors and their relative stop locations.
    public let gradient: Gradient

    /// The start point of the gradient, in unit space.
    public let startPoint: UnitPoint

    /// The end point of the gradient, in unit space.
    public let endPoint: UnitPoint

    /// Creates a linear gradient from a base gradient.
    public init(gradient: Gradient, startPoint: UnitPoint, endPoint: UnitPoint) {
        self.gradient = gradient
        self.startPoint = startPoint
        self.endPoint = endPoint
    }

    /// Creates a linear gradient from a collection of colors.
    public init(colors: [Color], startPoint: UnitPoint, endPoint: UnitPoint) {
        self.init(gradient: Gradient(colors: colors), startPoint: startPoint, endPoint: endPoint)
    }

    /// Creates a linear gradient from a collection of color stops.
    public init(stops: [Gradient.Stop], startPoint: UnitPoint, endPoint: UnitPoint) {
        self.init(gradient: Gradient(stops: stops), startPoint: startPoint, endPoint: endPoint)
    }

    /// A linear gradient whose colors are concrete and whose points still depend on the bounds.
    public struct Resolved: ShapeStyle, Equatable, Hashable, Sendable {
        public typealias Resolved = LinearGradient.Resolved

        let gradient: ResolvedGradient
        let startPoint: UnitPoint
        let endPoint: UnitPoint

        public func resolve(in _: EnvironmentValues) -> LinearGradient.Resolved {
            self
        }
    }

    public func resolve(in environment: EnvironmentValues) -> LinearGradient.Resolved {
        Resolved(
            gradient: ResolvedGradient(gradient, in: environment), startPoint: startPoint,
            endPoint: endPoint,
        )
    }
}

extension LinearGradient: View {
    /// The gradient is shown by filling a rectangle with it. This is a compile-only stub until the view graph renders (F9).
    public var body: _ShapeView<Rectangle, LinearGradient> {
        Rectangle().fill(self)
    }
}

extension LinearGradient.Resolved: ResolvedShadingConvertible {
    func resolvedShading(in bounds: Rect3D) -> GraphicsContext.ResolvedShading {
        .gradient(gradient, .axial(startPoint.point(in: bounds), endPoint.point(in: bounds)), [])
    }
}

public extension ShapeStyle where Self == LinearGradient {
    /// A linear gradient defined by a collection of colors.
    static func linearGradient(colors: [Color], startPoint: UnitPoint, endPoint: UnitPoint)
        -> LinearGradient
    {
        LinearGradient(colors: colors, startPoint: startPoint, endPoint: endPoint)
    }

    /// A linear gradient defined by a collection of color stops.
    static func linearGradient(
        stops: [Gradient.Stop], startPoint: UnitPoint, endPoint: UnitPoint,
    ) -> LinearGradient {
        LinearGradient(stops: stops, startPoint: startPoint, endPoint: endPoint)
    }

    /// A linear gradient defined by a base gradient.
    static func linearGradient(
        _ gradient: Gradient, startPoint: UnitPoint, endPoint: UnitPoint,
    ) -> LinearGradient {
        LinearGradient(gradient: gradient, startPoint: startPoint, endPoint: endPoint)
    }
}

extension UnitPoint {
    /// The point of `bounds` that this unit point maps to: `x = minX + x * width`.
    func point(in bounds: Rect3D) -> Point3D {
        Point3D(x: bounds.minX + x * bounds.size.width, y: bounds.minY + y * bounds.size.height)
    }
}
