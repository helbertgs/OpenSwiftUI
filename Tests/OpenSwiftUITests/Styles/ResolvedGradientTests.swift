//
// ResolvedGradientTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI
import Testing

@Suite("ResolvedGradient")
struct ResolvedGradientTests {
    static let black = Color.Resolved(red: 0, green: 0, blue: 0)
    static let white = Color.Resolved(red: 1, green: 1, blue: 1)
    static let red = Color.Resolved(red: 1, green: 0, blue: 0)
    static let blue = Color.Resolved(red: 0, green: 0, blue: 1)

    static func gradient(_ colors: [(Double, Color.Resolved)], linear: Bool = false) -> ResolvedGradient {
        ResolvedGradient(stops: colors.map { ResolvedGradient.Stop(location: $0.0, color: $0.1) }, interpolatesInLinearLight: linear)
    }

    @Test func `midpoint of black to white is half in SRGB by default`() {
        let mid = Self.gradient([(0, Self.black), (1, Self.white)]).color(at: 0.5)
        #expect(abs(mid.red - 0.5) < 1e-9)
        #expect(abs(mid.linearRed - SRGBTransfer.decode(0.5)) < 1e-9)
    }

    @Test func `linear color interpolates linear components`() {
        let mid = Self.gradient([(0, Self.black), (1, Self.white)], linear: true).color(at: 0.5)
        #expect(abs(mid.linearRed - 0.5) < 1e-9)
    }

    @Test func `result is premultiplied`() {
        let half = Color.Resolved(colorSpace: .sRGBLinear, red: 1, green: 0.5, blue: 0, opacity: 0.5)
        let result = Self.gradient([(0, half)]).color(at: 0.3)
        #expect(abs(result.linearRed - 0.5) < 1e-12 && abs(result.linearGreen - 0.25) < 1e-12)
        #expect(result.opacity == 0.5)
    }

    @Test func `interpolates before premultiplying`() {
        let clear = Color.Resolved(colorSpace: .sRGBLinear, red: 1, green: 1, blue: 1, opacity: 0)
        let opaque = Color.Resolved(colorSpace: .sRGBLinear, red: 1, green: 1, blue: 1, opacity: 1)
        let mid = Self.gradient([(0, clear), (1, opaque)], linear: true).color(at: 0.5)
        #expect(abs(mid.opacity - 0.5) < 1e-12)
        #expect(abs(mid.linearRed - 0.5) < 1e-12)
    }

    @Test func `pad clamps outside the range`() {
        let g = Self.gradient([(0, Self.red), (1, Self.blue)])
        #expect(g.color(at: -3) == g.color(at: 0))
        #expect(g.color(at: 7) == g.color(at: 1))
        #expect(g.color(at: 0).linearRed == 1 && g.color(at: 1).linearBlue == 1)
    }

    @Test func `repeat starts again`() {
        let g = Self.gradient([(0, Self.black), (1, Self.white)])
        let a = g.color(at: 1.25, spread: .repeat)
        let b = g.color(at: 0.25)
        #expect(abs(a.linearRed - b.linearRed) < 1e-12)
        #expect(abs(g.color(at: -0.75, spread: .repeat).linearRed - b.linearRed) < 1e-12)
    }

    @Test func `mirror runs back and forth`() {
        let g = Self.gradient([(0, Self.black), (1, Self.white)])
        let b = g.color(at: 0.25)
        #expect(abs(g.color(at: 1.75, spread: .mirror).linearRed - b.linearRed) < 1e-12)
        #expect(abs(g.color(at: 2.25, spread: .mirror).linearRed - b.linearRed) < 1e-12)
        #expect(abs(g.color(at: -0.25, spread: .mirror).linearRed - b.linearRed) < 1e-12)
    }

    @Test func `spread follows the options`() {
        #expect(ResolvedGradient.Spread(options: []) == .pad)
        #expect(ResolvedGradient.Spread(options: .repeat) == .repeat)
        #expect(ResolvedGradient.Spread(options: .mirror) == .mirror)
        #expect(ResolvedGradient.Spread(options: [.mirror, .repeat]) == .repeat)
        #expect(ResolvedGradient.Spread(options: .linearColor) == .pad)
    }

    @Test func `zero stops is clear and one stop is constant`() {
        let empty = ResolvedGradient(stops: [])
        #expect(empty.color(at: 0.5).opacity == 0)
        let single = Self.gradient([(0.7, Self.red)])
        #expect(single.color(at: 0).linearRed == 1)
        #expect(single.color(at: 1).linearRed == 1)
    }

    @Test func `stops are sorted and clamped`() {
        let g = Self.gradient([(1.5, Self.blue), (-1, Self.red), (0.5, Self.white)])
        #expect(g.stops.map(\.location) == [0, 0.5, 1])
        #expect(g.stops[0].color == Self.red && g.stops[2].color == Self.blue)
    }

    @Test func `equal locations keep insertion order`() {
        let g = Self.gradient([(0.5, Self.red), (0.5, Self.blue)])
        #expect(g.stops.map(\.color) == [Self.red, Self.blue])
        #expect(g.color(at: 0.4).linearRed == 1)
        #expect(g.color(at: 0.6).linearBlue == 1)
    }

    @Test func `more than 128 stops are resampled`() {
        let stops = (0 ..< 300).map { i in
            ResolvedGradient.Stop(location: Double(i) / 299, color: Color.Resolved(colorSpace: .sRGBLinear, red: Double(i) / 299, green: 0, blue: 0))
        }
        let g = ResolvedGradient(stops: stops, interpolatesInLinearLight: true)
        #expect(g.stops.count == 128)
        #expect(g.stops.first?.location == 0 && g.stops.last?.location == 1)
        #expect(abs(g.color(at: 0.5).linearRed - 0.5) < 1e-9)
        for (i, stop) in g.stops.enumerated() {
            #expect(abs(stop.location - Double(i) / 127) < 1e-12)
        }
    }

    @Test func `builds from A public gradient`() {
        let env = EnvironmentValues()
        let g = ResolvedGradient(Gradient(colors: [.black, .white]), options: .linearColor, in: env)
        #expect(g.interpolatesInLinearLight)
        #expect(g.stops.count == 2)
        #expect(!ResolvedGradient(Gradient(colors: [.black]), in: env).interpolatesInLinearLight)
    }
}
