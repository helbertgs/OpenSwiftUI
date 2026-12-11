//
// SoftwareImageTests.swift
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
@Suite("SoftwareImage")
struct SoftwareImageTests {
    typealias S = SoftwareTestSupport

    static let red = Pixel(red: 255, green: 0, blue: 0, alpha: 255)
    static let green = Pixel(red: 0, green: 255, blue: 0, alpha: 255)
    static let blue = Pixel(red: 0, green: 0, blue: 255, alpha: 255)
    static let white = Pixel(red: 255, green: 255, blue: 255, alpha: 255)

    static func bitmap(_ pixels: [Pixel], width: Int, height: Int) -> GraphicsImage {
        GraphicsImage(width: width, height: height, pixels: pixels.flatMap { [$0.red, $0.green, $0.blue, $0.alpha] })
    }

    static var quad: Image { Image(graphicsImage: bitmap([red, green, blue, white], width: 2, height: 2)) }

    static func draw(_ image: Image, in rect: Rect3D, size: Double = 8, environment: EnvironmentValues = EnvironmentValues(), _ prepare: (inout GraphicsContext) -> Void = { _ in }) throws -> Pixel.Surface {
        let list = GraphicsContext.record(size: Size3D(width: size, height: size), environment: environment) { context in
            prepare(&context)
            context.draw(image, in: rect)
        }
        return try Software.Renderer.render(list, size: Size3D(width: size, height: size))
    }

    @Test func `nearest neighbour keeps hard edges`() throws {
        let s = try Self.draw(Self.quad.resizable().interpolation(.none), in: Rect3D(x: 0, y: 0, width: 4, height: 4), size: 4)
        for (x, y, want) in [(0, 0, Self.red), (1, 1, Self.red), (2, 0, Self.green), (3, 1, Self.green), (0, 2, Self.blue), (1, 3, Self.blue), (2, 2, Self.white), (3, 3, Self.white)] {
            #expect(s.pixel(x: x, y: y) == want, "\(x),\(y)")
        }
    }

    @Test(arguments: [Image.Interpolation.low, .medium, .high])
    func `bilinear blends across the edge`(_ interpolation: Image.Interpolation) throws {
        let s = try Self.draw(Self.quad.resizable().interpolation(interpolation), in: Rect3D(x: 0, y: 0, width: 4, height: 4), size: 4)
        let between = try #require(s.pixel(x: 1, y: 0))
        #expect(between != Self.red && between != Self.green)
        #expect(between.red > 0 && between.green > 0) // both neighbours contribute
        #expect(s.pixel(x: 0, y: 0) == Self.red) // the corner keeps its color (clamped)
    }

    @Test func `tiling repeats at natural size`() throws {
        let s = try Self.draw(Self.quad.resizable(resizingMode: .tile).interpolation(.none), in: Rect3D(x: 0, y: 0, width: 8, height: 8))
        for y in 0 ..< 8 { for x in 0 ..< 8 {
            #expect(s.pixel(x: x, y: y) == s.pixel(x: x % 2, y: y % 2), "\(x),\(y)")
        } }
        #expect(s.pixel(x: 0, y: 0) == Self.red && s.pixel(x: 1, y: 0) == Self.green && s.pixel(x: 0, y: 1) == Self.blue)
    }

    @Test func `cap insets keep the ends at natural size`() throws {
        let strip = Image(graphicsImage: Self.bitmap([Self.red, Self.green, Self.blue], width: 3, height: 1))
            .resizable(capInsets: EdgeInsets(top: 0, leading: 1, bottom: 0, trailing: 1)).interpolation(.none)
        let s = try Self.draw(strip, in: Rect3D(x: 0, y: 0, width: 9, height: 1), size: 9)
        #expect(s.pixel(x: 0, y: 0) == Self.red)
        #expect((1 ... 7).allSatisfy { s.pixel(x: $0, y: 0) == Self.green })
        #expect(s.pixel(x: 8, y: 0) == Self.blue)
    }

    @Test func `template images are pure tint`() throws {
        var env = EnvironmentValues()
        env.foregroundStyle = AnyShapeStyle(Color.blue)
        let bitmap = Self.bitmap([Self.white, .init(red: 0, green: 0, blue: 0, alpha: 0), Self.green, Self.red], width: 2, height: 2)
        let s = try Self.draw(Image(graphicsImage: bitmap).resizable().interpolation(.none).renderingMode(.template), in: Rect3D(x: 0, y: 0, width: 4, height: 4), size: 4, environment: env)
        let blue = Pixel(red: 0, green: 122, blue: 255, alpha: 255) // sRGB of Color.blue
        #expect(s.pixel(x: 0, y: 0) == blue)
        #expect(s.pixel(x: 2, y: 0)?.alpha == 0) // the transparent source pixel stays clear
        #expect(s.pixel(x: 0, y: 2) == blue && s.pixel(x: 3, y: 3) == blue) // colors are ignored
    }

    @Test func `images follow the transform`() throws {
        let s = try Self.draw(Self.quad.resizable().interpolation(.none), in: Rect3D(x: 0, y: 0, width: 2, height: 2)) { $0.translateBy(x: 4, y: 4); $0.scaleBy(x: 2, y: 2) }
        #expect(s.pixel(x: 4, y: 4) == Self.red && s.pixel(x: 7, y: 7) == Self.white)
        #expect(s.pixel(x: 3, y: 3)?.alpha == 0)
    }

    @Test func `partly transparent pixels composite over the backdrop`() throws {
        let half = Pixel(red: 128, green: 0, blue: 0, alpha: 128) // premultiplied 50% red
        let list = GraphicsContext.record(size: Size3D(width: 2, height: 2)) { context in
            context.fill(Path(Rect3D(x: 0, y: 0, width: 2, height: 2)), with: .color(.white))
            context.draw(Image(graphicsImage: Self.bitmap([half], width: 1, height: 1)), in: Rect3D(x: 0, y: 0, width: 2, height: 2))
        }
        let s = try Software.Renderer.render(list, size: Size3D(width: 2, height: 2))
        let p = try #require(s.pixel(x: 0, y: 0))
        #expect(p.alpha == 255 && p.red > 200 && p.green > 100 && p.green < 200)
    }

    @Test func `empty destinations and singular transforms draw nothing`() throws {
        let s = try Self.draw(Self.quad, in: Rect3D(x: 0, y: 0, width: 4, height: 4)) { $0.scaleBy(x: 0, y: 1) }
        #expect(S.count(s) { $0.alpha > 0 } == 0)
    }

    @Test func `non antialiased edges are hard`() throws {
        let img = Self.quad.resizable().interpolation(.none).antialiased(false)
        let s = try Self.draw(img, in: Rect3D(x: 0.5, y: 0.5, width: 4, height: 4), size: 6)
        #expect(S.count(s) { $0.alpha > 0 && $0.alpha < 255 } == 0)
        let soft = try Self.draw(Self.quad.resizable().interpolation(.none), in: Rect3D(x: 0.5, y: 0.5, width: 4, height: 4), size: 6)
        #expect(S.count(soft) { $0.alpha > 0 && $0.alpha < 255 } > 0)
    }
}
