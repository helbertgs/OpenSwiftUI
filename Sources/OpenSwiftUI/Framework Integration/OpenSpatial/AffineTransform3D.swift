//
// AffineTransform3D.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import OpenSpatial

/// 2D helpers on top of OpenSpatial's `AffineTransform3D`, with `CGAffineTransform` semantics.
///
/// The convention is row vectors: a point `p` maps to `p * M`, so `t1.concatenating(t2)` applies `t1` first.
/// A positive rotation turns +x toward +y, which is clockwise on a y-down screen.
/// `isIdentity` already exists in OpenSpatial.
extension AffineTransform3D {
    /// Creates a transform from the six 2D entries, keeping the rest as identity.
    init(a: Double, b: Double, c: Double, d: Double, tx: Double, ty: Double) {
        self.init(matrix: [
            [a, b, 0, 0],
            [c, d, 0, 0],
            [0, 0, 1, 0],
            [tx, ty, 0, 1],
        ])
    }

    /// The six 2D entries `(a, b, c, d, tx, ty)`.
    var components2D: (a: Double, b: Double, c: Double, d: Double, tx: Double, ty: Double) {
        let m = matrix
        return (m[0][0], m[0][1], m[1][0], m[1][1], m[3][0], m[3][1])
    }

    /// A translation by `(x, y)`.
    static func translation(x: Double, y: Double) -> AffineTransform3D {
        AffineTransform3D(a: 1, b: 0, c: 0, d: 1, tx: x, ty: y)
    }

    /// A scale by `(x, y)` around the origin.
    static func scale(x: Double, y: Double) -> AffineTransform3D {
        AffineTransform3D(a: x, b: 0, c: 0, d: y, tx: 0, ty: 0)
    }

    /// A rotation around the origin. Positive angles turn +x toward +y.
    static func rotation(_ angle: Angle2D) -> AffineTransform3D {
        let c = cos(angle.radians)
        let s = sin(angle.radians)
        return AffineTransform3D(a: c, b: s, c: -s, d: c, tx: 0, ty: 0)
    }

    /// Returns the transform that applies `self` first and `other` second.
    func concatenating(_ other: AffineTransform3D) -> AffineTransform3D {
        let l = components2D
        let r = other.components2D
        return AffineTransform3D(
            a: l.a * r.a + l.b * r.c,
            b: l.a * r.b + l.b * r.d,
            c: l.c * r.a + l.d * r.c,
            d: l.c * r.b + l.d * r.d,
            tx: l.tx * r.a + l.ty * r.c + r.tx,
            ty: l.tx * r.b + l.ty * r.d + r.ty,
        )
    }

    /// The inverse transform, or `nil` if the 2D part is not invertible.
    func inverted() -> AffineTransform3D? {
        let t = components2D
        let det = t.a * t.d - t.b * t.c
        guard det != 0, det.isFinite else { return nil }
        let a = t.d / det
        let b = -t.b / det
        let c = -t.c / det
        let d = t.a / det
        return AffineTransform3D(
            a: a, b: b, c: c, d: d,
            tx: -(t.tx * a + t.ty * c),
            ty: -(t.tx * b + t.ty * d),
        )
    }

    /// Transforms a point, ignoring z.
    func apply(to point: Point3D) -> Point3D {
        let t = components2D
        return Point3D(
            x: point.x * t.a + point.y * t.c + t.tx,
            y: point.x * t.b + point.y * t.d + t.ty,
            z: 0,
        )
    }

    /// The bounding box of the four transformed corners of `rect`.
    func apply(to rect: Rect3D) -> Rect3D {
        let r = rect.standardized
        let corners = [
            apply(to: Point3D(x: r.minX, y: r.minY)),
            apply(to: Point3D(x: r.maxX, y: r.minY)),
            apply(to: Point3D(x: r.maxX, y: r.maxY)),
            apply(to: Point3D(x: r.minX, y: r.maxY)),
        ]
        let xs = corners.map(\.x)
        let ys = corners.map(\.y)
        let minX = xs.min()!
        let maxX = xs.max()!
        let minY = ys.min()!
        let maxY = ys.max()!
        return Rect3D(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }
}
