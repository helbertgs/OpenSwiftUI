//
// BlendModeTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI
import Testing

@Suite("BlendMode")
struct BlendModeTests {
    static let all: [GraphicsContext.BlendMode] = [
        .normal, .darken, .multiply, .colorBurn, .plusDarker,
        .lighten, .screen, .colorDodge, .plusLighter,
        .overlay, .softLight, .hardLight,
        .difference, .exclusion,
        .hue, .saturation, .color, .luminosity,
        .clear, .copy, .sourceIn, .sourceOut, .sourceAtop,
        .destinationOver, .destinationIn, .destinationOut, .destinationAtop, .xor,
    ]

    @Test func `has twenty eight distinct raw values`() {
        let raws = Self.all.map(\.rawValue)
        #expect(raws.count == 28)
        #expect(Set(raws).count == 28)
        #expect(raws == Array(0 ... 27))
        #expect(GraphicsContext.BlendMode.normal.rawValue == 0)
    }

    @Test(arguments: BlendModeTests.all)
    func `round trips through raw value`(_ mode: GraphicsContext.BlendMode) {
        #expect(GraphicsContext.BlendMode(rawValue: mode.rawValue) == mode)
    }
}
