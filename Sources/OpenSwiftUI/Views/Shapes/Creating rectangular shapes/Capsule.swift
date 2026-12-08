//
// Capsule.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

/// A capsule shape aligned inside the frame of the view containing it.
///
/// A capsule shape is equivalent to a rounded rectangle where the corner radius is chosen as half the length of the rectangle's smallest edge.
@frozen
public struct Capsule : Shape {

    /// The style of corners drawn by the shape.
    public var style: RoundedCornerStyle

    /// Creates a new capsule shape.
    @inlinable public init(style: RoundedCornerStyle = .continuous) {
        self.style = style
    }

    /// Describes this shape as a path within a rectangular frame of reference.
    public func path(in rect: Rect3D) -> Path {
        Path(roundedRect: rect, cornerRadius: min(rect.size.width, rect.size.height) / 2, style: style)
    }

    /// The behavior this shape uses for different layout directions.
    public var layoutDirectionBehavior: LayoutDirectionBehavior {
        .mirrors(in: .leftToRight)
    }
}

extension Capsule : InsettableShape {

    /// Returns an inset shape whose rectangle is smaller by `amount` on every side.
    public func inset(by amount: Double) -> some InsettableShape {
        _Inset(amount: amount, style: style)
    }

    struct _Inset : InsettableShape {
        var amount: Double
        var style: RoundedCornerStyle

        init(amount: Double, style: RoundedCornerStyle) {
            self.amount = amount
            self.style = style
        }

        func path(in rect: Rect3D) -> Path {
            Capsule(style: style).path(in: rect.insetBy(dx: amount, dy: amount))
        }

        var layoutDirectionBehavior: LayoutDirectionBehavior {
            .mirrors(in: .leftToRight)
        }

        func inset(by amount: Double) -> Capsule._Inset {
            var copy = self
            copy.amount += amount
            return copy
        }

        typealias InsetShape = Capsule._Inset
    }
}
