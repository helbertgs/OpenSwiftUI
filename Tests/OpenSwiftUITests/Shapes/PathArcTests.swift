//
// PathArcTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import OpenSpatial
@testable import OpenSwiftUI
import Testing

@Suite("PathArc")
struct PathArcTests {
    static func close(_ a: Point3D?, _ x: Double, _ y: Double, tolerance: Double = 1e-9) -> Bool {
        guard let a else { return false }
        return abs(a.x - x) <= tolerance && abs(a.y - y) <= tolerance
    }

    @Test func `start and end points`() {
        var path = Path()
        path.addArc(center: Point3D(x: 10, y: 20), radius: 5, startAngle: Angle2D(degrees: 0), endAngle: Angle2D(degrees: 90), clockwise: false)
        #expect(Self.close(path.elements.first.flatMap { if case let .move(to: p) = $0 { p } else { nil } }, 15, 20))
        #expect(Self.close(path.currentPoint, 10, 25))
    }

    @Test func `counter clockwise from zero to ninety passes through plus Y`() {
        // y-down: was (cx, cy + r) in OCG's math, kept because angles go from +x toward +y.
        var path = Path()
        path.addArc(center: Point3D(x: 0, y: 0), radius: 10, startAngle: Angle2D(degrees: 0), endAngle: Angle2D(degrees: 90), clockwise: false)
        #expect(Self.close(path.currentPoint, 0, 10))
        #expect(path.boundingRect.maxY > 9.99)
        #expect(path.boundingRect.minY > -1e-9)
    }

    @Test func `clockwise keeps the core graphics meaning`() {
        var path = Path()
        path.addArc(center: .zero, radius: 10, startAngle: Angle2D(degrees: 0), endAngle: Angle2D(degrees: 90), clockwise: true)
        // The long way round: 270° through -y and -x.
        #expect(path.boundingRect.minY < -9.99)
        #expect(path.boundingRect.minX < -9.99)
        #expect(Self.close(path.currentPoint, 0, 10))
    }

    @Test func `full circle ends at its start`() {
        var path = Path()
        path.addArc(center: Point3D(x: 3, y: 4), radius: 2, startAngle: .zero, endAngle: Angle2D(degrees: 360), clockwise: false)
        #expect(Self.close(path.currentPoint, 5, 4))
    }

    @Test(arguments: [(90.0, 1), (91.0, 2), (180.0, 2), (270.0, 3), (360.0, 4)])
    func `segment count is ceil of sweep over ninety`(_ degrees: Double, _ expected: Int) {
        var path = Path()
        path.addRelativeArc(center: .zero, radius: 10, startAngle: .zero, delta: Angle2D(degrees: degrees))
        var curves = 0
        path.forEach { if case .curve = $0 { curves += 1 } }
        #expect(curves == expected)
    }

    @Test func `negative delta turns the other way`() {
        var path = Path()
        path.addRelativeArc(center: .zero, radius: 10, startAngle: .zero, delta: Angle2D(degrees: -90))
        #expect(Self.close(path.currentPoint, 0, -10))
    }

    @Test func `existing current point gets A line to the arc start`() {
        var path = Path()
        path.move(to: Point3D(x: 0, y: 0))
        path.addArc(center: Point3D(x: 10, y: 10), radius: 5, startAngle: .zero, endAngle: Angle2D(degrees: 90), clockwise: false)
        #expect(path.elements[1] == .line(to: Point3D(x: 15, y: 10)))
    }

    @Test func `arc points stay on the circle`() {
        var path = Path()
        path.addArc(center: Point3D(x: 1, y: 2), radius: 7, startAngle: .zero, endAngle: Angle2D(degrees: 270), clockwise: false)
        let bounds = path.boundingRect
        #expect(abs(bounds.maxX - 8) < 1e-6 && abs(bounds.maxY - 9) < 1e-6 && abs(bounds.minX + 6) < 1e-6)
    }

    // MARK: Tangent arc

    @Test func `tangent arc corner ends on the second tangent point`() {
        var path = Path()
        path.move(to: Point3D(x: 0, y: 0))
        path.addArc(tangent1End: Point3D(x: 100, y: 0), tangent2End: Point3D(x: 100, y: 100), radius: 10)
        #expect(Self.close(path.currentPoint, 100, 10))
        #expect(path.elements[1] == .line(to: Point3D(x: 90, y: 0)))
    }

    @Test func `tangent arc collinear falls back to A line`() {
        var path = Path()
        path.move(to: Point3D(x: 0, y: 0))
        path.addArc(tangent1End: Point3D(x: 50, y: 0), tangent2End: Point3D(x: 100, y: 0), radius: 10)
        #expect(path.elements == [.move(to: Point3D(x: 0, y: 0)), .line(to: Point3D(x: 50, y: 0))])
    }

    @Test func `tangent arc with zero radius falls back to A line`() {
        var path = Path()
        path.move(to: Point3D(x: 0, y: 0))
        path.addArc(tangent1End: Point3D(x: 100, y: 0), tangent2End: Point3D(x: 100, y: 100), radius: 0)
        #expect(path.elements == [.move(to: Point3D(x: 0, y: 0)), .line(to: Point3D(x: 100, y: 0))])
    }

    @Test func `tangent arc applies the transform consistently`() {
        var path = Path()
        path.move(to: Point3D(x: 0, y: 0))
        path.addArc(tangent1End: Point3D(x: 100, y: 0), tangent2End: Point3D(x: 100, y: 100), radius: 10, transform: .translation(x: 0, y: 0))
        var shifted = Path()
        shifted.move(to: Point3D(x: 5, y: 7))
        shifted.addArc(tangent1End: Point3D(x: 100, y: 0), tangent2End: Point3D(x: 100, y: 100), radius: 10, transform: .translation(x: 5, y: 7))
        #expect(Self.close(shifted.currentPoint, 105, 17))
    }
}
