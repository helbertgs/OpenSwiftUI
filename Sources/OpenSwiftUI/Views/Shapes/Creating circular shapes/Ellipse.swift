//
// Ellipse.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

/// An ellipse aligned inside the frame of the view containing it.
@frozen
public struct Ellipse : Shape {

    /// Describes this shape as a path within a rectangular frame of reference.
    public func path(in rect: Rect3D) -> Path {
        Path(ellipseIn: rect)
    }

    /// The behavior this shape uses for different layout directions.
    public var layoutDirectionBehavior: LayoutDirectionBehavior {
        .mirrors(in: .leftToRight)
    }

    /// Creates a new ellipse shape.
    @inlinable public init() {
    }
}

extension Ellipse : InsettableShape {

    /// Returns an inset shape whose rectangle is smaller by `amount` on every side.
    public func inset(by amount: Double) -> some InsettableShape {
        _Inset(amount: amount)
    }

    struct _Inset : InsettableShape {
        var amount: Double

        init(amount: Double) {
            self.amount = amount
        }

        func path(in rect: Rect3D) -> Path {
            Path(ellipseIn: rect.insetBy(dx: amount, dy: amount))
        }

        var layoutDirectionBehavior: LayoutDirectionBehavior {
            .mirrors(in: .leftToRight)
        }

        func inset(by amount: Double) -> Ellipse._Inset {
            var copy = self
            copy.amount += amount
            return copy
        }

        typealias InsetShape = Ellipse._Inset
    }
}
