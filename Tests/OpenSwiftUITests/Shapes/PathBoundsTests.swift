//
// PathBoundsTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
import Testing
@testable import OpenSwiftUI

@Suite("PathBounds")
struct PathBoundsTests {
    @Test func cubicBoundsUseTheCurveNotTheControlPoints() {
        var path = Path()
        path.move(to: Point3D(x: 0, y: 0))
        path.addCurve(to: Point3D(x: 100, y: 0), control1: Point3D(x: 0, y: 100), control2: Point3D(x: 100, y: 100))
        let bounds = path.boundingRect
        #expect(abs(bounds.size.height - 75) < 1e-9)
        #expect(bounds.minX == 0 && abs(bounds.maxX - 100) < 1e-9)
    }

    @Test func quadBoundsUseTheCurve() {
        var path = Path()
        path.move(to: Point3D(x: 0, y: 0))
        path.addQuadCurve(to: Point3D(x: 10, y: 0), control: Point3D(x: 5, y: 10))
        #expect(abs(path.boundingRect.size.height - 5) < 1e-9)
    }

    @Test func ellipseBoundsEqualItsRect() {
        let rect = Rect3D(x: 10, y: 20, width: 40, height: 30)
        let bounds = Path(ellipseIn: rect).boundingRect
        #expect(abs(bounds.minX - 10) < 1e-9 && abs(bounds.minY - 20) < 1e-9)
        #expect(abs(bounds.size.width - 40) < 1e-9 && abs(bounds.size.height - 30) < 1e-9)
    }

    @Test func emptyPathIsNull() {
        #expect(Path().boundingRect == Rect3D.null)
        #expect(Path().boundingRect.isNull)
    }

    @Test func lineBounds() {
        var path = Path()
        path.move(to: Point3D(x: 5, y: 5))
        path.addLine(to: Point3D(x: -5, y: 15))
        #expect(path.boundingRect == Rect3D(x: -5, y: 5, width: 10, height: 10))
    }
}
