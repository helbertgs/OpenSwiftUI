//
// PathContainsTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@Suite("PathContains")
struct PathContainsTests {
    static var nested: Path {
        var path = Path()
        path.addRect(Rect3D(x: 0, y: 0, width: 20, height: 20))
        path.addRect(Rect3D(x: 5, y: 5, width: 10, height: 10))
        return path
    }

    @Test func `non zero and even odd disagree inside the doubly wound region`() {
        let center = Point3D(x: 10, y: 10)
        let ring = Point3D(x: 2, y: 2)
        #expect(Self.nested.contains(center))
        #expect(!Self.nested.contains(center, eoFill: true))
        #expect(Self.nested.contains(ring))
        #expect(Self.nested.contains(ring, eoFill: true))
        #expect(!Self.nested.contains(Point3D(x: 25, y: 10)))
    }

    @Test func `opposite winding cancels under non zero`() {
        var path = Path(Rect3D(x: 0, y: 0, width: 20, height: 20))
        path.move(to: Point3D(x: 5, y: 5))
        path.addLine(to: Point3D(x: 5, y: 15))
        path.addLine(to: Point3D(x: 15, y: 15))
        path.addLine(to: Point3D(x: 15, y: 5))
        path.closeSubpath()
        #expect(!path.contains(Point3D(x: 10, y: 10)))
        #expect(path.contains(Point3D(x: 2, y: 2)))
    }

    @Test func `open subpath is closed implicitly`() {
        var path = Path()
        path.move(to: Point3D(x: 0, y: 0))
        path.addLine(to: Point3D(x: 10, y: 0))
        path.addLine(to: Point3D(x: 10, y: 10))
        #expect(path.contains(Point3D(x: 8, y: 2)))
        #expect(!path.contains(Point3D(x: 2, y: 8)))
    }

    @Test func `curves are flattened for the test`() {
        let circle = Path(ellipseIn: Rect3D(x: 0, y: 0, width: 100, height: 100))
        #expect(circle.contains(Point3D(x: 50, y: 50)))
        #expect(circle.contains(Point3D(x: 85, y: 50)))
        #expect(!circle.contains(Point3D(x: 95, y: 95)))
    }

    @Test func `points on the boundary are inside`() {
        let rect = Path(Rect3D(x: 0, y: 0, width: 10, height: 10))
        #expect(rect.contains(Point3D(x: 0, y: 5)))
        #expect(rect.contains(Point3D(x: 10, y: 10)))
        #expect(rect.contains(Point3D(x: 5, y: 0), eoFill: true))
    }

    @Test func `empty path contains nothing`() {
        #expect(!Path().contains(.zero))
        #expect(!Path().contains(.zero, eoFill: true))
    }

    @Test func `queries use user space when the transform is applied to the path`() {
        let moved = Path(Rect3D(x: 0, y: 0, width: 5, height: 5)).applying(.translation(x: 10, y: 20))
        #expect(moved.contains(Point3D(x: 12, y: 22)))
        #expect(!moved.contains(Point3D(x: 2, y: 2)))
    }
}
