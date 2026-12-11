//
// Rect3D.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

/// 2D helpers on top of OpenSpatial's `Rect3D`. All of them ignore z: origin z is 0 and depth is 0.
///
/// `union(_:)`, `intersection(_:)`, `standardized` and `contains(point:)` already exist in OpenSpatial,
/// and `contains(_: Point3D)` lives in `HitTestTree.swift`.
extension Rect3D {
    /// Creates a flat rectangle (z origin 0, depth 0).
    init(x: Double, y: Double, width: Double, height: Double) {
        self.init(
            origin: Point3D(x: x, y: y, z: 0), size: Size3D(width: width, height: height, depth: 0),
        )
    }

    /// The smallest x of the standardized rectangle.
    var minX: Double { standardized.origin.x }

    /// The x of the center of the standardized rectangle.
    var midX: Double { standardized.origin.x + standardized.size.width / 2 }

    /// The largest x of the standardized rectangle.
    var maxX: Double { standardized.origin.x + standardized.size.width }

    /// The smallest y of the standardized rectangle.
    var minY: Double { standardized.origin.y }

    /// The y of the center of the standardized rectangle.
    var midY: Double { standardized.origin.y + standardized.size.height / 2 }

    /// The largest y of the standardized rectangle.
    var maxY: Double { standardized.origin.y + standardized.size.height }

    /// Whether the rectangle has zero width or zero height.
    ///
    /// OpenSpatial's `isEmpty` also looks at the depth, so it is always `true` for a flat 2D rectangle.
    var isEmpty2D: Bool { size.width == 0 || size.height == 0 }

    /// The standardized rectangle moved inwards by `dx` and `dy` on each side.
    ///
    /// A rectangle that is too small to be inset collapses to a zero-size rectangle at its center.
    func insetBy(dx: Double, dy: Double) -> Rect3D {
        let rect = standardized
        let width = rect.size.width - 2 * dx
        let height = rect.size.height - 2 * dy
        if width < 0 || height < 0 {
            return Rect3D(x: rect.midX, y: rect.midY, width: 0, height: 0)
        }
        return Rect3D(x: rect.origin.x + dx, y: rect.origin.y + dy, width: width, height: height)
    }

    /// The rectangle moved by `dx` and `dy`, keeping its size.
    func offsetBy(dx: Double, dy: Double) -> Rect3D {
        Rect3D(origin: Point3D(x: origin.x + dx, y: origin.y + dy, z: 0), size: size)
    }
}

extension Rect3D {
    /// The null rectangle: it has infinite origin and no extent, and is the identity of `union` for bounds code.
    static let null = Rect3D(origin: Point3D.infinity, size: Size3D.zero)

    /// Whether this is the null rectangle.
    var isNull: Bool {
        origin.x.isInfinite || origin.y.isInfinite || origin.x.isNaN || origin.y.isNaN
    }
}
