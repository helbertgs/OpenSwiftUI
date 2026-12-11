//
// SoftwareFilterTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@Suite("SoftwareFilter")
struct SoftwareFilterTests {
    typealias S = SoftwareTestSupport

    static func blurred(_ radius: Double, width: Double = 40) throws -> Pixel.Surface {
        let list = DisplayList(items: [S.effect(.filter(.blur(radius: radius)), [S.rect(10, 10, 20, 20)])])
        return try S.render(list, width: width, height: width)
    }

    static func alphaSum(_ s: Pixel.Surface) -> Int {
        var total = 0
        for y in 0 ..< s.height { for x in 0 ..< s.width { total += Int(s.pixel(x: x, y: y)!.alpha) } }
        return total
    }

    // MARK: US-067

    @Test func `radius zero equals no blur`() throws {
        let plain = try S.render(DisplayList(items: [S.rect(10, 10, 20, 20)]), width: 40, height: 40)
        #expect(try Self.blurred(0) == plain)
    }

    @Test func `blur conserves alpha within one percent`() throws {
        let plain = try S.render(DisplayList(items: [S.rect(10, 10, 20, 20)]), width: 40, height: 40)
        let blurred = try Self.blurred(6)
        let a = Double(Self.alphaSum(plain)), b = Double(Self.alphaSum(blurred))
        #expect(abs(a - b) / a < 0.01)
        #expect(blurred != plain)
    }

    @Test func `blurred edge is A monotonic ramp`() throws {
        let s = try Self.blurred(6)
        let alphas = (0 ..< 40).map { Int(s.pixel(x: $0, y: 20)!.alpha) }
        let rising = alphas[0 ... 20], falling = alphas[20 ... 39]
        #expect(zip(rising, rising.dropFirst()).allSatisfy { $0 <= $1 })
        #expect(zip(falling, falling.dropFirst()).allSatisfy { $0 >= $1 })
        #expect(alphas[10] > 0 && alphas[10] < 255) // the edge itself is half covered
        #expect(alphas[5] > 0) // the blur spills past the original edge
    }

    @Test func `blur is symmetric`() throws {
        let s = try Self.blurred(4)
        for d in 1 ..< 8 { #expect(try abs(Int(#require(s.pixel(x: 10 - d, y: 20)?.alpha)) - Int(#require(s.pixel(x: 29 + d, y: 20)?.alpha))) <= 1) }
    }

    @Test func `blur is clipped and scaled`() throws {
        let list = DisplayList(items: [S.effect(.clip(Path(Rect3D(x: 0, y: 0, width: 20, height: 40)), FillStyle(), []), [
            S.effect(.filter(.blur(radius: 6)), [S.rect(10, 10, 20, 20)]),
        ])])
        let s = try S.render(list, width: 40, height: 40)
        #expect(s.pixel(x: 25, y: 20) == S.clear)
        #expect(try #require(s.pixel(x: 15, y: 20)?.alpha) > 0)
    }

    @Test func `kernels are normalized and sigma is half the radius`() {
        let kernel = Software.Filters.kernel(sigma: 2)
        #expect(kernel.count == 13) // half-width ceil(3 * 2) = 6
        #expect(abs(kernel.reduce(0, +) - 1) < 1e-12)
        #expect(Software.Filters.sigma(radius: 8, transform: .scale(x: 2, y: 2)) == 8)
        #expect(Software.Filters.sigma(radius: -1, transform: .identity) == 0)
        #expect(Software.Filters.sigma(radius: .nan, transform: .identity) == 0)
    }

    @Test func `unsupported filters throw`() {
        let list = DisplayList(items: [S.effect(.filter(.colorInvert), [S.rect(0, 0, 4, 4)])])
        #expect(throws: RenderingError.self) { try S.render(list, width: 8, height: 8) }
    }

    // MARK: US-068

    static func shadowed(_ options: GraphicsContext.ShadowOptions = [], radius: Double = 0) throws -> Pixel.Surface {
        let filter = GraphicsContext.Filter.shadow(color: .black, radius: radius, x: 6, y: 6, options: options)
        let list = DisplayList(items: [S.effect(.filter(filter), [S.rect(4, 4, 8, 8)])])
        return try S.render(list, width: 24, height: 24)
    }

    @Test func `shadow appears at the offset and content stays on top`() throws {
        let s = try Self.shadowed()
        #expect(s.pixel(x: 15, y: 15) == .init(red: 0, green: 0, blue: 0, alpha: 255)) // shadow only
        #expect(s.pixel(x: 5, y: 5) == S.red) // content, away from the shadow
        #expect(s.pixel(x: 11, y: 11) == S.red) // content over the shadow
        #expect(s.pixel(x: 20, y: 20) == S.clear)
    }

    @Test func `shadow only drops the content`() throws {
        let s = try Self.shadowed(.shadowOnly)
        #expect(s.pixel(x: 5, y: 5) == S.clear)
        #expect(s.pixel(x: 15, y: 15)?.alpha == 255)
    }

    @Test func `shadow above draws over the content`() throws {
        let s = try Self.shadowed(.shadowAbove)
        #expect(s.pixel(x: 11, y: 11) == .init(red: 0, green: 0, blue: 0, alpha: 255))
        #expect(s.pixel(x: 5, y: 5) == S.red)
    }

    @Test func `blurred shadow softens its edge`() throws {
        let s = try Self.shadowed(radius: 4)
        let edge = try #require(s.pixel(x: 18, y: 15))
        #expect(edge.alpha > 0 && edge.alpha < 255)
        #expect(try #require(s.pixel(x: 22, y: 22)?.alpha) < #require(s.pixel(x: 15, y: 15)?.alpha))
    }

    @Test func `unsupported shadow options throw`() {
        for option in [GraphicsContext.ShadowOptions.disablesGroup, .invertsAlpha] {
            #expect(throws: RenderingError.self) { try Self.shadowed(option) }
        }
    }
}
