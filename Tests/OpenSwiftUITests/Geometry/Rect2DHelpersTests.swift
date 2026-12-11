//
// Rect2DHelpersTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@Suite("Rect2DHelpers")
struct Rect2DHelpersTests {
    @Test func `initializer builds flat rectangle`() {
        let rect = Rect3D(x: 1.5, y: -2, width: 3, height: 4.5)
        #expect(rect.origin == Point3D(x: 1.5, y: -2, z: 0))
        #expect(rect.size == Size3D(width: 3, height: 4.5, depth: 0))
    }

    @Test func `edges and midpoints`() {
        let rect = Rect3D(x: 10, y: 20, width: 30, height: 40)
        #expect(rect.minX == 10 && rect.midX == 25 && rect.maxX == 40)
        #expect(rect.minY == 20 && rect.midY == 40 && rect.maxY == 60)
    }

    @Test func `negative size standardizes`() {
        let rect = Rect3D(origin: Point3D(x: 40, y: 30), size: Size3D(width: -24, height: -18))
        let standard = rect.standardized
        #expect(standard.origin.x == 16 && standard.origin.y == 12)
        #expect(standard.size.width == 24 && standard.size.height == 18)
        #expect(rect.minX == 16 && rect.maxX == 40 && rect.minY == 12 && rect.maxY == 30)
    }

    @Test func emptiness() {
        #expect(Rect3D(x: 0, y: 0, width: 0, height: 5).isEmpty2D)
        #expect(Rect3D(x: 0, y: 0, width: 5, height: 0).isEmpty2D)
        #expect(!Rect3D(x: 0, y: 0, width: 5, height: 5).isEmpty2D)
    }

    @Test func `inset and offset`() {
        let rect = Rect3D(x: 0, y: 0, width: 10, height: 20)
        #expect(rect.insetBy(dx: 1, dy: 2) == Rect3D(x: 1, y: 2, width: 8, height: 16))
        #expect(rect.insetBy(dx: -1, dy: -1) == Rect3D(x: -1, y: -1, width: 12, height: 22))
        let collapsed = rect.insetBy(dx: 6, dy: 0)
        #expect(collapsed.size.width == 0 && collapsed.midX == 5)
        #expect(rect.offsetBy(dx: 3, dy: -4) == Rect3D(x: 3, y: -4, width: 10, height: 20))
    }

    @Test func `union intersection contains`() {
        let a = Rect3D(x: 0, y: 0, width: 10, height: 10)
        let b = Rect3D(x: 5, y: 5, width: 10, height: 10)
        #expect(a.union(b) == Rect3D(x: 0, y: 0, width: 15, height: 15))
        #expect(a.intersection(b) == Rect3D(x: 5, y: 5, width: 5, height: 5))
        #expect(a.intersection(Rect3D(x: 20, y: 20, width: 1, height: 1)) == nil)
        #expect(a.contains(Point3D(x: 5, y: 5)))
        #expect(!a.contains(Point3D(x: 11, y: 5)))
    }
}
