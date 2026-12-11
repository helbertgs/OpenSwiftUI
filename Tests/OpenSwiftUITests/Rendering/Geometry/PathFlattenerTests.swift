//
// PathFlattenerTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import OpenSpatial
@testable import OpenSwiftUI
import Testing

@Suite("PathFlattener")
struct PathFlattenerTests {
    /// The largest distance from sampled curve points to the polyline.
    static func maxDeviation(of samples: [Point3D], from polyline: [Point3D]) -> Double {
        var worst = 0.0
        for sample in samples {
            var best = Double.infinity
            for i in 0 ..< (polyline.count - 1) {
                best = min(best, segmentDistance(sample, polyline[i], polyline[i + 1]))
            }
            worst = max(worst, best)
        }
        return worst
    }

    static func segmentDistance(_ p: Point3D, _ a: Point3D, _ b: Point3D) -> Double {
        let dx = b.x - a.x, dy = b.y - a.y
        let lengthSquared = dx * dx + dy * dy
        let t = lengthSquared == 0 ? 0 : min(1, max(0, ((p.x - a.x) * dx + (p.y - a.y) * dy) / lengthSquared))
        return hypot(p.x - (a.x + t * dx), p.y - (a.y + t * dy))
    }

    static func quadSamples(_ s: Point3D, _ c: Point3D, _ e: Point3D, scale: Double) -> [Point3D] {
        (0 ... 2000).map { i in
            let t = Double(i) / 2000, u = 1 - t
            return Point3D(x: scale * (u * u * s.x + 2 * u * t * c.x + t * t * e.x), y: scale * (u * u * s.y + 2 * u * t * c.y + t * t * e.y))
        }
    }

    static func cubicSamples(_ s: Point3D, _ c1: Point3D, _ c2: Point3D, _ e: Point3D, scale: Double) -> [Point3D] {
        (0 ... 2000).map { i in
            let t = Double(i) / 2000, u = 1 - t
            let x = u * u * u * s.x + 3 * u * u * t * c1.x + 3 * u * t * t * c2.x + t * t * t * e.x
            let y = u * u * u * s.y + 3 * u * u * t * c1.y + 3 * u * t * t * c2.y + t * t * t * e.y
            return Point3D(x: scale * x, y: scale * y)
        }
    }

    @Test(arguments: [1.0, 4.0])
    func `quadratic stays within tolerance`(_ scale: Double) throws {
        let s = Point3D(x: 0, y: 0), c = Point3D(x: 40, y: 80), e = Point3D(x: 80, y: 0)
        var path = Path()
        path.move(to: s)
        path.addQuadCurve(to: e, control: c)
        let lines = PathFlattener.flatten(path, transform: .scale(x: scale, y: scale))
        let polyline = try #require(lines.first).points
        #expect(polyline.first == Point3D(x: 0, y: 0))
        #expect(polyline.last == Point3D(x: 80 * scale, y: 0))
        #expect(Self.maxDeviation(of: Self.quadSamples(s, c, e, scale: scale), from: polyline) <= 0.25 + 1e-9)
    }

    @Test(arguments: [1.0, 4.0])
    func `cubic stays within tolerance`(_ scale: Double) throws {
        let s = Point3D(x: 0, y: 0), c1 = Point3D(x: 0, y: 100), c2 = Point3D(x: 100, y: 100), e = Point3D(x: 100, y: 0)
        var path = Path()
        path.move(to: s)
        path.addCurve(to: e, control1: c1, control2: c2)
        let polyline = try #require(PathFlattener.flatten(path, transform: .scale(x: scale, y: scale)).first).points
        #expect(Self.maxDeviation(of: Self.cubicSamples(s, c1, c2, e, scale: scale), from: polyline) <= 0.25 + 1e-9)
        #expect(polyline.count > 4)
    }

    @Test(arguments: [1.0, 4.0])
    func `circle stays within tolerance`(_ scale: Double) throws {
        let path = Path(ellipseIn: Rect3D(x: 0, y: 0, width: 60, height: 60))
        let polyline = try #require(PathFlattener.flatten(path, transform: .scale(x: scale, y: scale)).first)
        #expect(polyline.isClosed)
        let radius = 30 * scale
        var closed = polyline.points
        closed.append(closed[0])
        for i in 0 ..< (closed.count - 1) {
            // Each chord midpoint may sit at most `tolerance` inside the circle.
            let mid = Point3D(x: (closed[i].x + closed[i + 1].x) / 2, y: (closed[i].y + closed[i + 1].y) / 2)
            let distance = hypot(mid.x - radius, mid.y - radius)
            #expect(radius - distance <= 0.25 + 1e-6)
        }
    }

    @Test func `arc stays within tolerance`() throws {
        var path = Path()
        path.addArc(center: Point3D(x: 50, y: 50), radius: 40, startAngle: .zero, endAngle: Angle2D(degrees: 200), clockwise: false)
        let polyline = try #require(PathFlattener.flatten(path, tolerance: 0.1).first).points
        for i in 0 ..< (polyline.count - 1) {
            let mid = Point3D(x: (polyline[i].x + polyline[i + 1].x) / 2, y: (polyline[i].y + polyline[i + 1].y) / 2)
            #expect(abs(hypot(mid.x - 50, mid.y - 50) - 40) <= 0.1 + 1e-6)
        }
    }

    @Test func `line is two points`() {
        var path = Path()
        path.move(to: Point3D(x: 1, y: 2))
        path.addLine(to: Point3D(x: 5, y: 6))
        let lines = PathFlattener.flatten(path)
        #expect(lines == [PathFlattener.Polyline(points: [Point3D(x: 1, y: 2), Point3D(x: 5, y: 6)], isClosed: false)])
    }

    @Test func `subpaths and closure are preserved`() {
        var path = Path(Rect3D(x: 0, y: 0, width: 10, height: 10))
        path.move(to: Point3D(x: 20, y: 20))
        path.addLine(to: Point3D(x: 30, y: 20))
        let lines = PathFlattener.flatten(path)
        #expect(lines.count == 2)
        #expect(lines[0].isClosed && lines[0].points.count == 4)
        #expect(!lines[1].isClosed && lines[1].points.count == 2)
    }

    @Test func `transform is applied before flattening`() throws {
        let path = Path(Rect3D(x: 1, y: 1, width: 2, height: 2))
        let lines = PathFlattener.flatten(path, transform: .translation(x: 10, y: 0))
        #expect(try #require(lines.first).points.first == Point3D(x: 11, y: 1))
    }

    @Test func `empty path has no polylines`() {
        #expect(PathFlattener.flatten(Path()).isEmpty)
    }
}
