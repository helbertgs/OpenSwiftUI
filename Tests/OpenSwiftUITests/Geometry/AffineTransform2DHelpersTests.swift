//
// AffineTransform2DHelpersTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import OpenSpatial
@testable import OpenSwiftUI
import Testing

@Suite("AffineTransform2DHelpers")
struct AffineTransform2DHelpersTests {
    static func close(_ p: Point3D, _ x: Double, _ y: Double) -> Bool {
        abs(p.x - x) < 1e-9 && abs(p.y - y) < 1e-9
    }

    @Test func `six value initializer fills entries`() {
        let t = AffineTransform3D(a: 2, b: 3, c: 4, d: 5, tx: 6, ty: 7)
        let c = t.components2D
        #expect(c.a == 2 && c.b == 3 && c.c == 4 && c.d == 5 && c.tx == 6 && c.ty == 7)
        #expect(AffineTransform3D(a: 1, b: 0, c: 0, d: 1, tx: 0, ty: 0).isIdentity)
    }

    @Test func `translation and scale`() {
        let p = Point3D(x: 1, y: 2)
        #expect(Self.close(AffineTransform3D.translation(x: 5, y: -3).apply(to: p), 6, -1))
        #expect(Self.close(AffineTransform3D.scale(x: 2, y: 3).apply(to: p), 2, 6))
    }

    @Test func `rotation turns plus X toward plus Y`() {
        let t = AffineTransform3D.rotation(Angle2D(degrees: 90))
        #expect(Self.close(t.apply(to: Point3D(x: 1, y: 0)), 0, 1))
        #expect(Self.close(t.apply(to: Point3D(x: 0, y: 1)), -1, 0))
    }

    @Test func `concatenation applies receiver first`() {
        let translate = AffineTransform3D.translation(x: 10, y: 0)
        let scale = AffineTransform3D.scale(x: 2, y: 2)
        let origin = Point3D(x: 0, y: 0)
        #expect(Self.close(translate.concatenating(scale).apply(to: origin), 20, 0))
        #expect(Self.close(scale.concatenating(translate).apply(to: origin), 10, 0))
    }

    @Test func `inverse undoes the transform`() throws {
        let t = AffineTransform3D.rotation(Angle2D(degrees: 30))
            .concatenating(.scale(x: 2, y: 3))
            .concatenating(.translation(x: 4, y: -5))
        let inverse = try #require(t.inverted())
        let p = Point3D(x: 3, y: 7)
        let back = inverse.apply(to: t.apply(to: p))
        #expect(Self.close(back, 3, 7))
        #expect(AffineTransform3D.scale(x: 0, y: 1).inverted() == nil)
    }

    @Test func `rect application returns bounding box`() {
        let rect = Rect3D(x: 0, y: 0, width: 2, height: 1)
        let rotated = AffineTransform3D.rotation(Angle2D(degrees: 90)).apply(to: rect)
        #expect(abs(rotated.minX - -1) < 1e-9 && abs(rotated.maxX) < 1e-9)
        #expect(abs(rotated.minY) < 1e-9 && abs(rotated.maxY - 2) < 1e-9)
        let moved = AffineTransform3D.translation(x: 3, y: 4).apply(to: rect)
        #expect(moved == Rect3D(x: 3, y: 4, width: 2, height: 1))
    }
}
