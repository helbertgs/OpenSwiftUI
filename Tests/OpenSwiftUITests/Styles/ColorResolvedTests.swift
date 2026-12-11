//
// ColorResolvedTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI
import Testing

@Suite("Color.Resolved")
struct ColorResolvedTests {
    @Test func `decodes SRGB input`() {
        let color = Color.Resolved(red: 0.5, green: 0.5, blue: 0.5)
        #expect(abs(color.linearRed - 0.214041) < 1e-6)
        #expect(color.opacity == 1)
    }

    @Test func `red round trips through get and set`() {
        var color = Color.Resolved(red: 0, green: 0, blue: 0)
        color.red = 0.75
        #expect(abs(color.red - 0.75) < 1e-9)
        #expect(abs(color.linearRed - SRGBTransfer.decode(0.75)) < 1e-12)
    }

    @Test func `linear input is stored as given`() {
        let color = Color.Resolved(colorSpace: .sRGBLinear, red: 0.2, green: 0.4, blue: 0.6)
        #expect(color.linearRed == 0.2)
        #expect(color.linearGreen == 0.4)
        #expect(color.linearBlue == 0.6)
    }

    @Test func `display P 3 red is outside SRGB gamut`() {
        let color = Color.Resolved(colorSpace: .displayP3, red: 1, green: 0, blue: 0)
        #expect(color.linearRed > 1)
        #expect(color.linearGreen < 0)
    }

    @Test func `color init from resolved resolves back`() {
        let resolved = Color.Resolved(red: 0.1, green: 0.2, blue: 0.3, opacity: 0.4)
        #expect(Color(resolved).resolve(in: EnvironmentValues()) == resolved)
    }
}
