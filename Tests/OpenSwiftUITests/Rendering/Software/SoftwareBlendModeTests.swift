//
// SoftwareBlendModeTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@Suite("SoftwareBlendMode")
struct SoftwareBlendModeTests {
    typealias Mode = GraphicsContext.BlendMode

    /// Backdrop: straight (0.8, 0.4, 0.2) at alpha 1. Source: straight (0.2, 0.6, 0.9) at alpha 1.
    /// Expected values come from the W3C Compositing and Blending formulas, worked by hand.
    static let backdrop = SIMD4<Double>(0.8, 0.4, 0.2, 1)
    static let source = SIMD4<Double>(0.2, 0.6, 0.9, 1)

    static let expected: [(Mode, SIMD4<Double>)] = [
        (.normal, [0.2, 0.6, 0.9, 1]),
        (.multiply, [0.16, 0.24, 0.18, 1]),
        (.screen, [0.84, 0.76, 0.92, 1]),
        (.overlay, [0.68, 2 * 0.4 * 0.6, 2 * 0.2 * 0.9, 1]),
        (.darken, [0.2, 0.4, 0.2, 1]),
        (.lighten, [0.8, 0.6, 0.9, 1]),
        (.colorDodge, [1, 1, 1, 1]),
        (.colorBurn, [1 - min(1, (1 - 0.8) / 0.2), 1 - (1 - 0.4) / 0.6, 1 - min(1, (1 - 0.2) / 0.9), 1]),
        (.softLight, [0.8 - (1 - 0.4) * 0.8 * 0.2, 0.4 + (2 * 0.6 - 1) * (0.4.squareRoot() - 0.4) * 1, 0.2 + (2 * 0.9 - 1) * ((((16 * 0.2 - 12) * 0.2 + 4) * 0.2) - 0.2), 1]),
        (.hardLight, [2 * 0.8 * 0.2, 1 - 2 * (1 - 0.4) * (1 - 0.6), 1 - 2 * (1 - 0.2) * (1 - 0.9), 1]),
        (.difference, [0.6, 0.2, 0.7, 1]),
        (.exclusion, [0.8 + 0.2 - 2 * 0.16, 0.4 + 0.6 - 2 * 0.24, 0.2 + 0.9 - 2 * 0.18, 1]),
        (.plusDarker, [0, 0, 0.1, 1]),
        (.plusLighter, [1, 1, 1, 1]),
        (.clear, [0, 0, 0, 0]),
        (.copy, [0.2, 0.6, 0.9, 1]),
        (.sourceIn, [0.2, 0.6, 0.9, 1]),
        (.sourceOut, [0, 0, 0, 0]),
        (.sourceAtop, [0.2, 0.6, 0.9, 1]),
        (.destinationOver, [0.8, 0.4, 0.2, 1]),
        (.destinationIn, [0.8, 0.4, 0.2, 1]),
        (.destinationOut, [0, 0, 0, 0]),
        (.destinationAtop, [0.8, 0.4, 0.2, 1]),
        (.xor, [0, 0, 0, 0]),
    ]

    @Test(arguments: expected.indices)
    func `opaque separable and porter duff modes`(index: Int) {
        let (mode, want) = Self.expected[index]
        let got = Software.Blend.compose(mode, source: Self.source, destination: Self.backdrop)
        for lane in 0 ..< 4 { #expect(abs(got[lane] - want[lane]) <= 1.0 / 255, "\(mode) lane \(lane): \(got[lane]) vs \(want[lane])") }
    }

    @Test func `non separable modes`() throws {
        let b = SIMD3<Double>(0.8, 0.4, 0.2), s = SIMD3<Double>(0.2, 0.6, 0.9)
        let lum = Software.Blend.luminosity
        // color: source hue and saturation with the backdrop's luminosity
        let color = try #require(Software.Blend.nonSeparable(.color, backdrop: b, source: s))
        #expect(abs(lum(color) - lum(b)) < 1e-9)
        // luminosity: backdrop color with the source's luminosity
        let luminosity = try #require(Software.Blend.nonSeparable(.luminosity, backdrop: b, source: s))
        #expect(abs(lum(luminosity) - lum(s)) < 1e-9)
        // hue keeps the backdrop's saturation and luminosity
        let hue = try #require(Software.Blend.nonSeparable(.hue, backdrop: b, source: s))
        #expect(abs(lum(hue) - lum(b)) < 1e-9)
        #expect(abs(Software.Blend.saturation(hue) - Software.Blend.saturation(b)) < 1e-9)
        // saturation keeps the backdrop's hue luminosity, with the source's saturation
        let saturation = try #require(Software.Blend.nonSeparable(.saturation, backdrop: b, source: s))
        #expect(abs(lum(saturation) - lum(b)) < 1e-9)
        #expect(abs(Software.Blend.saturation(saturation) - Software.Blend.saturation(s)) < 1e-6)
        #expect(Software.Blend.nonSeparable(.multiply, backdrop: b, source: s) == nil)
        #expect(Software.Blend.setSaturation(SIMD3(0.5, 0.5, 0.5), to: 1) == .zero)
    }

    @Test func `translucent source mixes with the backdrop`() {
        let got = Software.Blend.compose(.multiply, source: SIMD4(0.2, 0.6, 0.9, 0.5), destination: Self.backdrop)
        // result = dp * (1 - sa) + blended * sa * da = backdrop * 0.5 + multiply * 0.5
        #expect(abs(got.x - (0.8 * 0.5 + 0.16 * 0.5)) < 1e-12)
        #expect(got.w == 1)
    }

    @Test func `over transparent backdrop behaves like normal`() {
        for mode in [Mode.multiply, .screen, .difference, .hue] {
            let got = Software.Blend.compose(mode, source: Self.source, destination: .zero)
            #expect(got == SIMD4(0.2 * 1, 0.6, 0.9, 1))
        }
    }

    @Test func `composite uses the blend mode`() throws {
        var surface = try #require(Pixel.Surface(width: 1, height: 1))
        surface.setPixel(.init(red: 0, green: 0, blue: 255, alpha: 255), x: 0, y: 0)
        Software.Composition.composite(source: Color.Resolved(red: 1, green: 0, blue: 0), coverage: 255, blendMode: .multiply, into: &surface, x: 0, y: 0)
        #expect(surface.pixel(x: 0, y: 0) == .init(red: 0, green: 0, blue: 0, alpha: 255)) // red x blue = black
    }
}
