//
// PathBuilderTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@Suite("PathBuilder")
struct PathBuilderTests {
    @Test func `rectangle starts at min corner and goes clockwise on Y down`() {
        let path = Path(Rect3D(x: 10, y: 20, width: 30, height: 40))
        #expect(path.elements == [
            .move(to: Point3D(x: 10, y: 20)),
            .line(to: Point3D(x: 40, y: 20)),
            .line(to: Point3D(x: 40, y: 60)),
            .line(to: Point3D(x: 10, y: 60)),
            .closeSubpath,
        ])
    }

    @Test func `negative rectangle is standardized`() {
        let negative = Rect3D(origin: Point3D(x: 40, y: 30), size: Size3D(width: -24, height: -18))
        #expect(Path(negative) == Path(negative.standardized))
        var viaAdd = Path()
        viaAdd.addRects([negative, negative])
        var expected = Path()
        expected.addRects([negative.standardized, negative.standardized])
        #expect(viaAdd == expected)
        #expect(Path(ellipseIn: negative) == Path(ellipseIn: negative.standardized))
    }

    @Test func `close subpath moves current point to the subpath start`() {
        var path = Path()
        path.move(to: Point3D(x: 5, y: 5))
        path.addLine(to: Point3D(x: 10, y: 5))
        path.addLine(to: Point3D(x: 10, y: 10))
        #expect(path.currentPoint == Point3D(x: 10, y: 10))
        path.closeSubpath()
        #expect(path.currentPoint == Point3D(x: 5, y: 5))
        path.closeSubpath()
        #expect(path.elements.count == 4)
    }

    @Test func `line without move starts A subpath`() {
        var path = Path()
        path.addLine(to: Point3D(x: 3, y: 4))
        #expect(path.elements == [.move(to: Point3D(x: 3, y: 4))])
        path.addLine(to: Point3D(x: 6, y: 8))
        #expect(path.elements.last == .line(to: Point3D(x: 6, y: 8)))
    }

    @Test func `drawing after close starts from the closed subpath start`() {
        var path = Path(Rect3D(x: 0, y: 0, width: 10, height: 10))
        path.addLine(to: Point3D(x: 20, y: 20))
        let elements = path.elements
        #expect(elements[5] == .move(to: Point3D(x: 0, y: 0)))
        #expect(elements[6] == .line(to: Point3D(x: 20, y: 20)))
    }

    @Test func `consecutive moves collapse`() {
        var path = Path()
        path.move(to: Point3D(x: 1, y: 1))
        path.move(to: Point3D(x: 2, y: 2))
        #expect(path.elements == [.move(to: Point3D(x: 2, y: 2))])
    }

    @Test func `add lines and transforms`() {
        var path = Path()
        path.addLines([Point3D(x: 0, y: 0), Point3D(x: 1, y: 0), Point3D(x: 1, y: 1)], transform: .translation(x: 10, y: 10))
        #expect(path.elements == [
            .move(to: Point3D(x: 10, y: 10)), .line(to: Point3D(x: 11, y: 10)), .line(to: Point3D(x: 11, y: 11)),
        ])
        var rect = Path()
        rect.addRect(Rect3D(x: 0, y: 0, width: 2, height: 2), transform: .scale(x: 2, y: 3))
        #expect(rect.boundingRect == Rect3D(x: 0, y: 0, width: 4, height: 6))
    }

    @Test func `add path appends with transform`() {
        var path = Path(Rect3D(x: 0, y: 0, width: 1, height: 1))
        path.addPath(Path(Rect3D(x: 0, y: 0, width: 1, height: 1)), transform: .translation(x: 5, y: 0))
        #expect(path.boundingRect == Rect3D(x: 0, y: 0, width: 6, height: 1))
        #expect(path.elements.count == 10)
    }

    @Test func `curves without current point start A subpath`() {
        var path = Path()
        path.addQuadCurve(to: Point3D(x: 4, y: 0), control: Point3D(x: 2, y: 2))
        #expect(path.elements.first == .move(to: Point3D(x: 2, y: 2)))
        #expect(path.currentPoint == Point3D(x: 4, y: 0))
    }
}
