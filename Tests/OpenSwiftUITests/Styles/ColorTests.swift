//
// ColorTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI
import Testing

@Suite("Color")
struct ColorTests {
    static let env = EnvironmentValues()

    static func srgb(_ c: Color) -> (Double, Double, Double, Double) {
        let r = c.resolve(in: env)
        return (r.red, r.green, r.blue, r.opacity)
    }

    @Test func `equality compares values`() {
        #expect(Color(red: 1, green: 0, blue: 0) == Color(red: 1, green: 0, blue: 0))
        #expect(Color(red: 1, green: 0, blue: 0).hashValue == Color(red: 1, green: 0, blue: 0).hashValue)
        #expect(Color.red.opacity(0.5) != Color.red)
        #expect(Color.red == Color.red)
    }

    @Test func `srgb is not stored as linear`() {
        let c = Color(red: 0.5, green: 0.5, blue: 0.5).resolve(in: Self.env)
        #expect(abs(c.linearRed - 0.214041) < 1e-6)
    }

    @Test func `opacity multiplies`() {
        let c = Color(red: 1, green: 0, blue: 0, opacity: 0.5).opacity(0.5).resolve(in: Self.env)
        #expect(c.opacity == 0.25)
        #expect(Color.red.opacity(0.5).opacity(0.5).resolve(in: Self.env).opacity == 0.25)
    }

    @Test func `white resolves`() {
        let (r, g, b, a) = Self.srgb(Color(white: 0.5, opacity: 0.3))
        #expect(abs(r - 0.5) < 1e-9 && abs(g - 0.5) < 1e-9 && abs(b - 0.5) < 1e-9)
        #expect(a == 0.3)
        let linear = Color(.sRGBLinear, white: 0.5).resolve(in: Self.env)
        #expect(linear.linearRed == 0.5)
    }

    @Test(arguments: [
        (0.0, 1.0, 0.0, 0.0),
        (120.0 / 360, 0.0, 1.0, 0.0),
        (240.0 / 360, 0.0, 0.0, 1.0),
        (60.0 / 360, 1.0, 1.0, 0.0),
        (0.5, 0.0, 1.0, 1.0),
    ])
    func `hue at full saturation and brightness`(_ hue: Double, _ red: Double, _ green: Double, _ blue: Double) {
        let (r, g, b, _) = Self.srgb(Color(hue: hue, saturation: 1, brightness: 1))
        #expect(abs(r - red) < 1e-9 && abs(g - green) < 1e-9 && abs(b - blue) < 1e-9)
    }

    @Test func `zero saturation is gray`() {
        let (r, g, b, _) = Self.srgb(Color(hue: 0.3, saturation: 0, brightness: 0.4))
        #expect(abs(r - 0.4) < 1e-9 && abs(g - 0.4) < 1e-9 && abs(b - 0.4) < 1e-9)
    }

    static let palette: [(String, Color, [Double])] = [
        ("red", .red, [1, 0.231, 0.188, 1]), ("orange", .orange, [1, 0.584, 0, 1]),
        ("yellow", .yellow, [1, 0.8, 0, 1]), ("green", .green, [0.204, 0.78, 0.349, 1]),
        ("mint", .mint, [0, 0.78, 0.745, 1]), ("teal", .teal, [0.188, 0.69, 0.78, 1]),
        ("cyan", .cyan, [0.196, 0.678, 0.902, 1]), ("blue", .blue, [0, 0.478, 1, 1]),
        ("indigo", .indigo, [0.345, 0.337, 0.839, 1]), ("purple", .purple, [0.686, 0.322, 0.871, 1]),
        ("pink", .pink, [1, 0.176, 0.333, 1]), ("brown", .brown, [0.635, 0.518, 0.369, 1]),
        ("gray", .gray, [0.557, 0.557, 0.576, 1]), ("black", .black, [0, 0, 0, 1]),
        ("white", .white, [1, 1, 1, 1]), ("clear", .clear, [0, 0, 0, 0]),
    ]

    @Test(arguments: ColorTests.palette)
    func `system palette`(_ entry: (String, Color, [Double])) {
        let (_, color, expected) = entry
        let (r, g, b, a) = Self.srgb(color)
        for (actual, want) in zip([r, g, b, a], expected) {
            #expect(abs(actual - want) <= 0.001, "\(entry.0)")
        }
    }
}
