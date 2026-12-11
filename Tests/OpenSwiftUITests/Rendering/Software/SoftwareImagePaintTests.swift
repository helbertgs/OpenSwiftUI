//
// SoftwareImagePaintTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@MainActor
@Suite("SoftwareImagePaint")
struct SoftwareImagePaintTests {
    typealias S = SoftwareTestSupport
    typealias T = SoftwareImageTests

    static func fill(_ shading: GraphicsContext.Shading, size: Double = 12, rect: Rect3D? = nil) throws -> Pixel.Surface {
        try S.render(width: size, height: size) {
            $0.fill(Path(rect ?? Rect3D(x: 0, y: 0, width: size, height: size)), with: shading)
        }
    }

    @Test func `image paint repeats from the top left of the shape`() throws {
        let s = try Self.fill(.style(ImagePaint(image: T.quad, scale: 2)), size: 12)
        // One tile is 4x4 points: red, green / blue, white quadrants of 2x2 pixels.
        #expect(s.pixel(x: 0, y: 0) == T.red && s.pixel(x: 2, y: 0) == T.green)
        #expect(s.pixel(x: 0, y: 2) == T.blue && s.pixel(x: 2, y: 2) == T.white)
        #expect(s.pixel(x: 4, y: 0) == T.red && s.pixel(x: 8, y: 4) == T.red && s.pixel(x: 11, y: 11) == T.white)
    }

    @Test func `shape style static member works`() throws {
        let s = try Self.fill(.style(.image(T.quad)), size: 4)
        #expect(s.pixel(x: 0, y: 0) == T.red && s.pixel(x: 1, y: 0) == T.green && s.pixel(x: 0, y: 1) == T.blue)
        #expect(s.pixel(x: 2, y: 2) == T.red) // repeats every 2 points
    }

    @Test func `shape offsets move the first tile`() throws {
        let s = try Self.fill(.style(ImagePaint(image: T.quad)), size: 8, rect: Rect3D(x: 1, y: 0, width: 6, height: 6))
        #expect(s.pixel(x: 1, y: 0) == T.red && s.pixel(x: 2, y: 0) == T.green)
    }

    @Test func `source rect selects part of the image`() throws {
        let right = Rect3D(x: 0.5, y: 0, width: 0.5, height: 1)
        let s = try Self.fill(.style(ImagePaint(image: T.quad, sourceRect: right)), size: 4)
        // Only the right column (green over white) repeats, one pixel wide.
        for x in 0 ..< 4 { #expect(s.pixel(x: x, y: 0) == T.green && s.pixel(x: x, y: 1) == T.white) }
    }

    @Test func `tiled image shading origin is the bottom left of A tile`() throws {
        let column = Image(graphicsImage: T.bitmap([T.red, T.green, T.blue], width: 1, height: 3))
        let shading = GraphicsContext.Shading.tiledImage(column, origin: Point3D(x: 0, y: 3))
        let s = try Self.fill(shading, size: 6)
        #expect(s.pixel(x: 0, y: 0) == T.red && s.pixel(x: 0, y: 1) == T.green && s.pixel(x: 0, y: 2) == T.blue)
        #expect(s.pixel(x: 0, y: 3) == T.red)
        let shifted = try Self.fill(.tiledImage(column, origin: Point3D(x: 0, y: 2)), size: 6) // tile top at y = -1
        #expect(shifted.pixel(x: 0, y: 0) == T.green && shifted.pixel(x: 0, y: 1) == T.blue && shifted.pixel(x: 0, y: 2) == T.red)
    }

    @Test func `scale and context resolve work`() throws {
        let column = Image(graphicsImage: T.bitmap([T.red, T.green], width: 1, height: 2))
        let s = try S.render(width: 4, height: 8) { context in
            let resolved = context.resolve(.tiledImage(column, origin: Point3D(x: 0, y: 4), scale: 2))
            context.fill(Path(Rect3D(x: 0, y: 0, width: 4, height: 8)), with: resolved)
        }
        #expect(s.pixel(x: 0, y: 0) == T.red && s.pixel(x: 0, y: 1) == T.red) // each pixel is 2 points tall
        #expect(s.pixel(x: 0, y: 2) == T.green && s.pixel(x: 3, y: 4) == T.red)
    }

    @Test func `missing images and bad scales draw nothing`() throws {
        let none = try Self.fill(.style(ImagePaint(image: Image(systemName: "star"))), size: 4)
        #expect(S.count(none) { $0.alpha > 0 } == 0)
        let badScale = try Self.fill(.style(ImagePaint(image: T.quad, scale: 0)), size: 4)
        #expect(S.count(badScale) { $0.alpha > 0 } == 0)
        let emptyRect = try Self.fill(.style(ImagePaint(image: T.quad, sourceRect: Rect3D(origin: .zero, size: Size3D(width: 0, height: 1, depth: 0)))), size: 4)
        #expect(S.count(emptyRect) { $0.alpha > 0 } == 0)
        let tiled = try Self.fill(.tiledImage(Image(systemName: "star"), origin: .zero), size: 4)
        #expect(S.count(tiled) { $0.alpha > 0 } == 0)
    }

    @Test func `tiled shadings are values`() {
        let a = GraphicsContext.ResolvedShading.tiledImage(T.bitmap([T.red], width: 1, height: 1), origin: .zero, sourceRect: .zero, scale: 1)
        #expect(a == a)
        #expect(a != .color(Color.Resolved(red: 0, green: 0, blue: 0)))
    }
}
