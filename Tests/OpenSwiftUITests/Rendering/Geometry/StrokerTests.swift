//
// StrokerTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import OpenSpatial
@testable import OpenSwiftUI
import Testing

@Suite("Stroker")
struct StrokerTests {
    static func line(_ x0: Double, _ y0: Double, _ x1: Double, _ y1: Double) -> Path {
        var path = Path()
        path.move(to: Point3D(x: x0, y: y0))
        path.addLine(to: Point3D(x: x1, y: y1))
        return path
    }

    static func subpathCount(_ path: Path) -> Int {
        var count = 0
        path.forEach { if case .move = $0 { count += 1 } }
        return count
    }

    static func box(_ path: Path) -> (Double, Double, Double, Double) {
        let b = path.boundingRect
        return (b.minX, b.minY, b.size.width, b.size.height)
    }

    // MARK: Caps

    @Test func `butt cap outline of A horizontal line`() {
        let outline = Stroker.outline(of: Self.line(0, 0, 10, 0), style: StrokeStyle(lineWidth: 2))
        let (x, y, w, h) = Self.box(outline)
        #expect(x == 0 && y == -1 && w == 10 && h == 2)
    }

    @Test func `square cap extends by half the width on each end`() {
        let outline = Stroker.outline(of: Self.line(0, 0, 10, 0), style: StrokeStyle(lineWidth: 2, lineCap: .square))
        let (x, y, w, h) = Self.box(outline)
        #expect(x == -1 && y == -1 && w == 12 && h == 2)
    }

    @Test func `round cap extends by half the width on each end`() {
        let outline = Stroker.outline(of: Self.line(0, 0, 10, 0), style: StrokeStyle(lineWidth: 2, lineCap: .round))
        let b = outline.boundingRect
        #expect(abs(b.minX + 1) < 1e-9 && abs(b.maxX - 11) < 1e-9)
        #expect(abs(b.minY + 1) < 1e-9 && abs(b.maxY - 1) < 1e-9)
    }

    @Test func `zero length subpath draws A dot only with round or square caps`() {
        var dot = Path()
        dot.move(to: Point3D(x: 5, y: 5))
        dot.addLine(to: Point3D(x: 5, y: 5))
        #expect(Stroker.outline(of: dot, style: StrokeStyle(lineWidth: 4)).isEmpty)
        #expect(!Stroker.outline(of: dot, style: StrokeStyle(lineWidth: 4, lineCap: .round)).isEmpty)
        let square = Stroker.outline(of: dot, style: StrokeStyle(lineWidth: 4, lineCap: .square)).boundingRect
        #expect(square == Rect3D(x: 3, y: 3, width: 4, height: 4))
    }

    // MARK: Joins

    static var corner: Path {
        var path = Path()
        path.move(to: Point3D(x: 0, y: 0))
        path.addLine(to: Point3D(x: 10, y: 0))
        path.addLine(to: Point3D(x: 10, y: 10))
        return path
    }

    @Test func `miter join reaches the corner of the offset lines`() {
        let b = Stroker.outline(of: Self.corner, style: StrokeStyle(lineWidth: 2, lineJoin: .miter)).boundingRect
        #expect(abs(b.maxX - 11) < 1e-9)
        #expect(abs(b.minY + 1) < 1e-9)
    }

    @Test func `bevel join cuts the corner`() {
        let outline = Stroker.outline(of: Self.corner, style: StrokeStyle(lineWidth: 2, lineJoin: .bevel))
        #expect(outline.contains(Point3D(x: 10.2, y: -0.2))) // inside the bevel triangle
        #expect(outline.contains(Point3D(x: 10.9, y: -0.9)) == false)
        #expect(outline.contains(Point3D(x: 10, y: 0)))
    }

    @Test func `miter join contains the corner point that bevel does not`() {
        let miter = Stroker.outline(of: Self.corner, style: StrokeStyle(lineWidth: 2, lineJoin: .miter))
        #expect(miter.contains(Point3D(x: 10.9, y: -0.9)))
    }

    @Test func `miter limit falls back to bevel`() {
        var sharp = Path()
        sharp.move(to: Point3D(x: 0, y: 0))
        sharp.addLine(to: Point3D(x: 10, y: 0))
        sharp.addLine(to: Point3D(x: 0, y: 1)) // a very sharp turn
        let limited = Stroker.outline(of: sharp, style: StrokeStyle(lineWidth: 2, lineJoin: .miter, miterLimit: 2)).boundingRect
        let unlimited = Stroker.outline(of: sharp, style: StrokeStyle(lineWidth: 2, lineJoin: .miter, miterLimit: 100)).boundingRect
        #expect(unlimited.maxX > limited.maxX + 1)
    }

    @Test func `round join stays within half width of the vertex`() {
        let b = Stroker.outline(of: Self.corner, style: StrokeStyle(lineWidth: 2, lineJoin: .round)).boundingRect
        #expect(abs(b.maxX - 11) < 1e-9 && abs(b.minY + 1) < 1e-9)
        let outline = Stroker.outline(of: Self.corner, style: StrokeStyle(lineWidth: 2, lineJoin: .round))
        #expect(!outline.contains(Point3D(x: 10.9, y: -0.9)))
    }

    @Test func `closed subpath has no caps and joins every corner`() {
        let rect = Path(Rect3D(x: 0, y: 0, width: 10, height: 10))
        let outline = Stroker.outline(of: rect, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .miter))
        let b = outline.boundingRect
        #expect(abs(b.minX + 1) < 1e-9 && abs(b.maxX - 11) < 1e-9)
        #expect(outline.contains(Point3D(x: -0.9, y: -0.9))) // miter corner
        #expect(!outline.contains(Point3D(x: 5, y: 5)))
    }

    // MARK: Widths

    @Test(arguments: [0.0, -1.0, Double.nan, Double.infinity])
    func `invalid width produces an empty outline`(_ width: Double) {
        #expect(Stroker.outline(of: Self.line(0, 0, 10, 0), style: StrokeStyle(lineWidth: width)).isEmpty)
    }

    @Test func `curves are stroked around their flattened shape`() {
        let circle = Path(ellipseIn: Rect3D(x: 0, y: 0, width: 100, height: 100))
        let outline = Stroker.outline(of: circle, style: StrokeStyle(lineWidth: 10))
        #expect(outline.contains(Point3D(x: 50, y: 2))) // on the ring
        #expect(!outline.contains(Point3D(x: 50, y: 50)))
        #expect(!outline.contains(Point3D(x: 50, y: -10)))
        #expect(abs(outline.boundingRect.size.width - 110) < 0.3)
    }

    // MARK: Dashes

    @Test func `dashes split the line`() {
        let outline = Stroker.outline(of: Self.line(0, 0, 20, 0), style: StrokeStyle(lineWidth: 2, dash: [5, 5]))
        #expect(Self.subpathCount(outline) == 2)
        #expect(outline.contains(Point3D(x: 2, y: 0)))
        #expect(!outline.contains(Point3D(x: 7, y: 0)))
        #expect(outline.contains(Point3D(x: 12, y: 0)))
    }

    @Test func `phase shifts the pattern`() {
        let outline = Stroker.outline(of: Self.line(0, 0, 20, 0), style: StrokeStyle(lineWidth: 2, dash: [5, 5], dashPhase: 5))
        #expect(!outline.contains(Point3D(x: 2, y: 0)))
        #expect(outline.contains(Point3D(x: 7, y: 0)))
        #expect(outline.boundingRect.minX == 5)
        #expect(Self.subpathCount(outline) == 2)
    }

    @Test func `dashes continue across joins`() {
        var path = Path()
        path.move(to: Point3D(x: 0, y: 0))
        path.addLine(to: Point3D(x: 8, y: 0))
        path.addLine(to: Point3D(x: 8, y: 8))
        let outline = Stroker.outline(of: path, style: StrokeStyle(lineWidth: 1, dash: [10, 100]))
        #expect(outline.contains(Point3D(x: 8, y: 1.5))) // the 10-long dash turns the corner
        #expect(!outline.contains(Point3D(x: 8, y: 6)))
    }

    @Test(arguments: [[Double](), [0, 0], [5, -1], [5, .nan], [.infinity, 1]])
    func `invalid dash patterns draw A solid line`(_ dash: [Double]) {
        let solid = Stroker.outline(of: Self.line(0, 0, 20, 0), style: StrokeStyle(lineWidth: 2))
        let dashed = Stroker.outline(of: Self.line(0, 0, 20, 0), style: StrokeStyle(lineWidth: 2, dash: dash))
        #expect(solid == dashed)
    }

    @Test func `odd patterns repeat`() {
        let outline = Stroker.outline(of: Self.line(0, 0, 30, 0), style: StrokeStyle(lineWidth: 2, dash: [5]))
        // [5] behaves as [5, 5]: painted 0-5, 10-15, 20-25.
        #expect(Self.subpathCount(outline) == 3)
    }

    @Test func `negative phase wraps`() {
        let a = Stroker.outline(of: Self.line(0, 0, 20, 0), style: StrokeStyle(lineWidth: 2, dash: [5, 5], dashPhase: -5))
        let b = Stroker.outline(of: Self.line(0, 0, 20, 0), style: StrokeStyle(lineWidth: 2, dash: [5, 5], dashPhase: 5))
        #expect(a.boundingRect == b.boundingRect)
    }
}
