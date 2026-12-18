//
// PathBoundsTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
import OpenSwiftUI
import Testing

@Suite("PathBounds")
struct PathBoundsTests {
    @Test func `cubic bounds use the curve not the control points`() {
        var path = Path()
        path.move(to: Point3D(x: 0, y: 0))
        path.addCurve(to: Point3D(x: 100, y: 0), control1: Point3D(x: 0, y: 100), control2: Point3D(x: 100, y: 100))
        let bounds = path.boundingRect
        #expect(abs(bounds.size.height - 75) < 1e-9)
        #expect(bounds.min.x == 0 && abs(bounds.max.x - 100) < 1e-9)
    }

    @Test func `quad bounds use the curve`() {
        var path = Path()
        path.move(to: Point3D(x: 0, y: 0))
        path.addQuadCurve(to: Point3D(x: 10, y: 0), control: Point3D(x: 5, y: 10))
        #expect(abs(path.boundingRect.size.height - 5) < 1e-9)
    }

    @Test func `ellipse bounds equal its rect`() {
        let rect = Rect3D(
            origin: Point3D(x: 10, y: 20),
            size: Size3D(width: 40, height: 30, depth: 0)
        )
        let bounds = Path(ellipseIn: rect).boundingRect
        #expect(abs(bounds.min.x - 10) < 1e-9 && abs(bounds.min.y - 20) < 1e-9)
        #expect(abs(bounds.size.width - 40) < 1e-9 && abs(bounds.size.height - 30) < 1e-9)
    }

    @Test func `empty path is null`() {
        #expect(Path().boundingRect == Rect3D.null)
        #expect(Path().boundingRect.isNull)
    }

    @Test func `line bounds`() {
        var path = Path()
        path.move(to: Point3D(x: 5, y: 5))
        path.addLine(to: Point3D(x: -5, y: 15))
        #expect(path.boundingRect == Rect3D(
            origin: Point3D(x: -5, y: 5),
            size: Size3D(width: 10, height: 10, depth: 0)
        ))
    }
}
