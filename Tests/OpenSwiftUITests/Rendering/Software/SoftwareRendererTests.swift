//
// SoftwareRendererTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import OpenSpatial
@testable import OpenSwiftUI
import Testing

/// Helpers shared by the software renderer suites.
enum SoftwareTestSupport {
    static func render(width: Double, height: Double, scale: Double = 1, _ body: (inout GraphicsContext) -> Void) throws -> Pixel.Surface {
        let size = Size3D(width: width, height: height)
        let list = GraphicsContext.record(size: size, body)
        return try Software.Renderer.render(list, size: size, scale: scale)
    }

    static func render(_ list: DisplayList, width: Double, height: Double, scale: Double = 1) throws -> Pixel.Surface {
        try Software.Renderer.render(list, size: Size3D(width: width, height: height), scale: scale)
    }

    static func item(_ value: DisplayList.Item.Value, frame: Rect3D = Rect3D(x: 0, y: 0, width: 1, height: 1)) -> DisplayList.Item {
        DisplayList.Item(frame: frame, value: value)
    }

    static func rect(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ color: Color = .red) -> DisplayList.Item {
        let r = Rect3D(x: x, y: y, width: w, height: h)
        return item(.content(.init(.shape(Path(r), .color(color.resolve(in: EnvironmentValues())), .fill(FillStyle())))), frame: r)
    }

    static func effect(_ e: DisplayList.Effect, _ items: [DisplayList.Item]) -> DisplayList.Item {
        item(.effect(e, DisplayList(items: items)))
    }

    static func count(_ surface: Pixel.Surface, where predicate: (Pixel) -> Bool) -> Int {
        var n = 0
        for y in 0 ..< surface.height { for x in 0 ..< surface.width where predicate(surface.pixel(x: x, y: y)!) { n += 1 } }
        return n
    }

    static let red = Pixel(red: 255, green: 59, blue: 48, alpha: 255)
    static let clear = Pixel(red: 0, green: 0, blue: 0, alpha: 0)
}

@Suite("Software.Renderer")
struct SoftwareRendererTests {
    typealias S = SoftwareTestSupport

    // MARK: US-057

    @Test func `red rect fills exactly four pixels`() throws {
        let surface = try S.render(width: 4, height: 4) { $0.fill(Path(Rect3D(x: 1, y: 1, width: 2, height: 2)), with: .color(.red)) }
        #expect(S.count(surface) { $0 == S.red } == 4)
        #expect(S.count(surface) { $0 == S.clear } == 12)
        #expect(surface.pixel(x: 1, y: 1) == S.red && surface.pixel(x: 2, y: 2) == S.red)
    }

    @Test func `scale two fills sixteen pixels`() throws {
        let surface = try S.render(width: 4, height: 4, scale: 2) { $0.fill(Path(Rect3D(x: 1, y: 1, width: 2, height: 2)), with: .color(.red)) }
        #expect(surface.width == 8 && surface.height == 8)
        #expect(S.count(surface) { $0 == S.red } == 16)
    }

    @Test(arguments: [(0.0, 4.0), (4.0, 0.0), (-1.0, 4.0), (4.0, .infinity)])
    func `invalid sizes throw`(width: Double, height: Double) {
        let size = Size3D(width: width, height: height)
        var renderer = Software.Renderer()
        #expect(throws: RenderingError.invalidSize(size)) {
            try renderer.render(DisplayList(), version: .init(value: 0), size: size, scale: 1)
        }
        #expect(renderer.surface == nil)
    }

    @Test func `nan size throws`() {
        var renderer = Software.Renderer()
        #expect(throws: RenderingError.self) { try renderer.render(DisplayList(), version: .init(value: 0), size: Size3D(width: .nan, height: 4), scale: 1) }
    }

    @Test func `invalid scale throws`() {
        var renderer = Software.Renderer()
        #expect(throws: RenderingError.self) { try renderer.render(DisplayList(), version: .init(value: 0), size: Size3D(width: 4, height: 4), scale: 0) }
    }

    @Test func `color content fills its frame`() throws {
        let item = S.item(.content(.init(.color(Color.red.resolve(in: EnvironmentValues())))), frame: Rect3D(x: 0, y: 1, width: 2, height: 1))
        let surface = try S.render(DisplayList(items: [item]), width: 4, height: 4)
        #expect(S.count(surface) { $0 == S.red } == 2)
        #expect(surface.pixel(x: 0, y: 1) == S.red && surface.pixel(x: 1, y: 1) == S.red)
    }

    @Test func `renderer keeps the last surface and huge sizes are rejected`() throws {
        var renderer = Software.Renderer()
        try renderer.render(DisplayList(), version: .init(value: 1), size: Size3D(width: 3, height: 2), scale: 1)
        #expect(renderer.surface?.width == 3 && renderer.surface?.height == 2)
        #expect(throws: RenderingError.self) {
            try renderer.render(DisplayList(), version: .init(value: 1), size: Size3D(width: 1e6, height: 1e6), scale: 1)
        }
    }

    @Test func `unsupported shadings throw`() {
        let shader = Shader(function: ShaderFunction(library: .default, name: "x"), arguments: [])
        let list = GraphicsContext.record(size: Size3D(width: 4, height: 4)) { $0.fill(Path(Rect3D(x: 0, y: 0, width: 4, height: 4)), with: .style(shader)) }
        #expect(throws: RenderingError.self) { try Software.Renderer.render(list, size: Size3D(width: 4, height: 4)) }
    }

    @Test func `singular transforms draw nothing`() throws {
        let surface = try S.render(width: 4, height: 4) {
            $0.scaleBy(x: 0, y: 1)
            $0.fill(Path(Rect3D(x: 0, y: 0, width: 4, height: 4)), with: .linearGradient(Gradient(colors: [.red, .blue]), startPoint: .zero, endPoint: Point3D(x: 4, y: 0)))
        }
        #expect(S.count(surface) { $0.alpha > 0 } == 0)
    }

    // MARK: US-058

    @Test func `circle has A solid center and soft edge`() throws {
        let surface = try S.render(width: 24, height: 24) { $0.fill(Path(ellipseIn: Rect3D(x: 2, y: 2, width: 20, height: 20)), with: .color(.red)) }
        #expect(surface.pixel(x: 12, y: 12) == S.red)
        #expect(surface.pixel(x: 0, y: 0) == S.clear)
        let partial = S.count(surface) { $0.alpha > 0 && $0.alpha < 255 }
        #expect(partial > 10)
        #expect(try #require(surface.pixel(x: 12, y: 2)?.alpha) > 0 && #require(surface.pixel(x: 12, y: 2)?.alpha) < 255 || #require(surface.pixel(x: 12, y: 2)?.alpha) == 255)
    }

    @Test func `even odd donut has an empty hole`() throws {
        var donut = Path()
        donut.addRect(Rect3D(x: 0, y: 0, width: 12, height: 12))
        donut.addRect(Rect3D(x: 4, y: 4, width: 4, height: 4))
        let evenOdd = try S.render(width: 12, height: 12) { $0.fill(donut, with: .color(.red), style: FillStyle(eoFill: true)) }
        #expect(evenOdd.pixel(x: 6, y: 6) == S.clear)
        #expect(evenOdd.pixel(x: 1, y: 1) == S.red)
        let winding = try S.render(width: 12, height: 12) { $0.fill(donut, with: .color(.red)) }
        #expect(winding.pixel(x: 6, y: 6) == S.red)
    }

    @Test func `y is down`() throws {
        let surface = try S.render(width: 4, height: 4) { $0.fill(Path(Rect3D(x: 0, y: 0, width: 4, height: 1)), with: .color(.red)) }
        #expect(surface.pixel(x: 2, y: 0) == S.red) // y = 0 is the top row
        #expect(surface.pixel(x: 2, y: 3) == S.clear)
        #expect(surface.bytes[0 ..< 4] == [255, 59, 48, 255][...])
    }

    // MARK: US-059

    @Test func `thin line at scale two covers two rows`() throws {
        let line = Path { $0.move(to: Point3D(x: 0, y: 4)); $0.addLine(to: Point3D(x: 8, y: 4)) }
        let surface = try S.render(width: 8, height: 8, scale: 2) { $0.stroke(line, with: .color(.red), lineWidth: 1) }
        let rows = (0 ..< surface.height).filter { surface.pixel(x: 8, y: $0)!.alpha == 255 }
        #expect(rows.count == 2)
    }

    @Test func `non uniform scale widens only across the scaled axis`() throws {
        let vertical = Path { $0.move(to: Point3D(x: 6.5, y: 0)); $0.addLine(to: Point3D(x: 6.5, y: 20)) }
        let horizontal = Path { $0.move(to: Point3D(x: 0, y: 6.5)); $0.addLine(to: Point3D(x: 20, y: 6.5)) }
        let v = try S.render(width: 60, height: 20) { $0.scaleBy(x: 3, y: 1); $0.stroke(vertical, with: .color(.red), lineWidth: 1) }
        let h = try S.render(width: 60, height: 20) { $0.scaleBy(x: 3, y: 1); $0.stroke(horizontal, with: .color(.red), lineWidth: 1) }
        let columns = (0 ..< 60).filter { v.pixel(x: $0, y: 10)!.alpha == 255 }.count
        let rows = (0 ..< 20).filter { h.pixel(x: 30, y: $0)!.alpha == 255 }.count
        #expect(columns == 3)
        #expect(rows == 1)
    }

    @Test func `dashed stroke leaves gaps`() throws {
        let line = Path { $0.move(to: Point3D(x: 0, y: 2)); $0.addLine(to: Point3D(x: 16, y: 2)) }
        let surface = try S.render(width: 16, height: 4) { $0.stroke(line, with: .color(.red), style: StrokeStyle(lineWidth: 2, dash: [4, 4])) }
        #expect(surface.pixel(x: 1, y: 2)?.alpha == 255)
        #expect(surface.pixel(x: 5, y: 2)?.alpha == 0)
        #expect(surface.pixel(x: 9, y: 2)?.alpha == 255)
    }
}
