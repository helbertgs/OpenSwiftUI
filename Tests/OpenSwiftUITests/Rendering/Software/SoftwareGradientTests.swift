//
// SoftwareGradientTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@Suite("SoftwareGradient")
struct SoftwareGradientTests {
    typealias S = SoftwareTestSupport
    static let blackWhite = Gradient(colors: [.black, .white])

    static func row(_ shading: GraphicsContext.Shading, width: Double, height: Double = 4) throws -> Pixel.Surface {
        try S.render(width: width, height: height) { $0.fill(Path(Rect3D(x: 0, y: 0, width: width, height: height)), with: shading) }
    }

    static func value(_ s: Pixel.Surface, _ x: Int, _ y: Int) -> Int { Int(s.pixel(x: x, y: y)!.red) }

    // MARK: US-064

    @Test func `middle of A black to white ramp is mid gray`() throws {
        let s = try Self.row(.linearGradient(Self.blackWhite, startPoint: .zero, endPoint: Point3D(x: 256, y: 0)), width: 256)
        let mid = Self.value(s, 127, 1)
        #expect(mid == 127 || mid == 128)
        #expect(Self.value(s, 0, 1) <= 1 && Self.value(s, 255, 1) >= 254)
    }

    @Test func `repeat and mirror give their sequences`() throws {
        let g = GraphicsContext.Shading.linearGradient(Self.blackWhite, startPoint: .zero, endPoint: Point3D(x: 4, y: 0), options: .repeat)
        let m = GraphicsContext.Shading.linearGradient(Self.blackWhite, startPoint: .zero, endPoint: Point3D(x: 4, y: 0), options: .mirror)
        let rep = try Self.row(g, width: 8), mir = try Self.row(m, width: 8)
        let up = [32, 96, 159, 223]
        for i in 0 ..< 4 {
            #expect(abs(Self.value(rep, i, 1) - up[i]) <= 1, "repeat \(i)")
            #expect(abs(Self.value(rep, i + 4, 1) - up[i]) <= 1, "repeat second \(i)")
            #expect(abs(Self.value(mir, i, 1) - up[i]) <= 1, "mirror \(i)")
            #expect(abs(Self.value(mir, i + 4, 1) - up[3 - i]) <= 1, "mirror back \(i)")
        }
    }

    @Test func `pad holds the edge colors`() throws {
        let s = try Self.row(.linearGradient(Self.blackWhite, startPoint: Point3D(x: 4, y: 0), endPoint: Point3D(x: 8, y: 0)), width: 12)
        #expect(Self.value(s, 0, 1) == 0 && Self.value(s, 11, 1) == 255)
    }

    @Test func `degenerate axes and transforms draw nothing`() throws {
        let same = try Self.row(.linearGradient(Self.blackWhite, startPoint: Point3D(x: 3, y: 3), endPoint: Point3D(x: 3, y: 3)), width: 8)
        #expect(S.count(same) { $0.alpha > 0 } == 0)
        let nan = try Self.row(.linearGradient(Self.blackWhite, startPoint: Point3D(x: .nan, y: 0), endPoint: Point3D(x: 3, y: 3)), width: 8)
        #expect(S.count(nan) { $0.alpha > 0 } == 0)
    }

    @Test func `gradients follow the transform`() throws {
        let s = try S.render(width: 8, height: 4) {
            $0.scaleBy(x: 2, y: 1)
            $0.fill(Path(Rect3D(x: 0, y: 0, width: 4, height: 4)), with: .linearGradient(Self.blackWhite, startPoint: .zero, endPoint: Point3D(x: 4, y: 0)))
        }
        #expect(abs(Self.value(s, 1, 1) - 48) <= 1 && abs(Self.value(s, 7, 1) - 239) <= 1)
    }

    @Test func `translucent stops blend with the background`() throws {
        let fade = Gradient(colors: [.white.opacity(0), .white])
        let s = try Self.row(.linearGradient(fade, startPoint: .zero, endPoint: Point3D(x: 8, y: 0)), width: 8)
        #expect(try #require(s.pixel(x: 0, y: 1)?.alpha) < #require(s.pixel(x: 7, y: 1)?.alpha))
    }

    // MARK: US-065

    static let two = Gradient(colors: [.red, .blue])
    static func color(_ s: Pixel.Surface, _ x: Int, _ y: Int) -> Pixel { s.pixel(x: x, y: y)! }

    @Test func `radial center and end radius`() throws {
        let s = try Self.row(.radialGradient(Self.two, center: Point3D(x: 10, y: 10), startRadius: 2, endRadius: 8), width: 20, height: 20)
        let first = try S.render(width: 1, height: 1) { $0.fill(Path(Rect3D(x: 0, y: 0, width: 1, height: 1)), with: .color(.red)) }.pixel(x: 0, y: 0)
        let last = try S.render(width: 1, height: 1) { $0.fill(Path(Rect3D(x: 0, y: 0, width: 1, height: 1)), with: .color(.blue)) }.pixel(x: 0, y: 0)
        #expect(Self.color(s, 10, 10) == first)
        #expect(Self.color(s, 19, 10) == last) // 9 pixels out, past the end radius
        #expect(Self.color(s, 10, 0) == last)
    }

    @Test func `bad radii draw nothing`() throws {
        for (a, b) in [(-1.0, 5.0), (0, -3), (0, .infinity), (.nan, 2)] {
            let s = try Self.row(.radialGradient(Self.two, center: Point3D(x: 4, y: 4), startRadius: a, endRadius: b), width: 8, height: 8)
            #expect(S.count(s) { $0.alpha > 0 } == 0, "\(a) \(b)")
        }
    }

    @Test func `two point gradient where one circle contains the other`() throws {
        let shading = GraphicsContext.Shading(storage: .gradient(Self.two, .radial2(Point3D(x: 8, y: 10), 1, Point3D(x: 12, y: 10), 6), []))
        let s = try Self.row(shading, width: 24, height: 20)
        let red = try Self.color(S.render(width: 1, height: 1) { $0.fill(Path(Rect3D(x: 0, y: 0, width: 1, height: 1)), with: .color(.red)) }, 0, 0)
        let blue = try Self.color(S.render(width: 1, height: 1) { $0.fill(Path(Rect3D(x: 0, y: 0, width: 1, height: 1)), with: .color(.blue)) }, 0, 0)
        #expect(Self.color(s, 8, 10) == red) // inside the small circle
        #expect(Self.color(s, 23, 19) == blue) // outside the big circle
        let between = Self.color(s, 14, 10)
        #expect(between != red && between != blue && between.alpha == 255)
    }

    // MARK: US-066

    static func compass(_ s: Pixel.Surface, center: Int, distance: Int) -> (east: Int, south: Int, west: Int, north: Int) {
        (value(s, center + distance, center), value(s, center, center + distance),
         value(s, center - distance - 1, center), value(s, center, center - distance - 1))
    }

    @Test func `conic gradient sweeps clockwise from the angle`() throws {
        let s = try Self.row(.conicGradient(Self.blackWhite, center: Point3D(x: 20, y: 20)), width: 40, height: 40)
        let c = Self.compass(s, center: 20, distance: 15)
        #expect(abs(c.east - 0) <= 8) // angle 0
        #expect(abs(c.south - 64) <= 8) // a quarter turn, toward +y
        #expect(abs(c.west - 128) <= 8)
        #expect(abs(c.north - 191) <= 8)
        let shifted = try Self.row(.conicGradient(Self.blackWhite, center: Point3D(x: 20, y: 20), angle: Angle2D(degrees: 90)), width: 40, height: 40)
        #expect(Self.value(shifted, 19, 35) <= 8) // just past the new start angle
    }

    @Test func `angular gradient pads outside its range`() throws {
        let shading = GraphicsContext.Shading(storage: .gradient(Self.blackWhite, .angular(Point3D(x: 20, y: 20), Angle2D(degrees: 0), Angle2D(degrees: 90)), []))
        let s = try Self.row(shading, width: 40, height: 40)
        let c = Self.compass(s, center: 20, distance: 15)
        #expect(c.east <= 8)
        #expect(c.south >= 247 && c.west >= 247 && c.north >= 247)
        let mid = Self.value(s, 20 + 11, 20 + 11) // 45 degrees
        #expect(abs(mid - 128) <= 8)
    }

    @Test func `elliptical gradient is radial in the rects unit space`() throws {
        let rect = Rect3D(x: 0, y: 0, width: 40, height: 20)
        let shading = GraphicsContext.Shading(storage: .gradient(Self.blackWhite, .elliptical(rect, 0, 0.5), []))
        let s = try S.render(width: 40, height: 20) { $0.fill(Path(rect), with: shading) }
        #expect(Self.value(s, 20, 10) <= 20) // center
        let east = Self.value(s, 38, 10), north = Self.value(s, 20, 1)
        #expect(east > 200 && north > 200)
        #expect(abs(east - north) <= 40) // same normalized distance on both axes
        #expect(Self.value(s, 30, 10) > Self.value(s, 25, 10))
    }
}
