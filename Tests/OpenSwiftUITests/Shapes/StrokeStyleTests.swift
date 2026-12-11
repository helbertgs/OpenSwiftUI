//
// StrokeStyleTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI
import Testing

@Suite("StrokeStyle")
struct StrokeStyleTests {
    @Test func defaults() {
        let style = StrokeStyle()
        #expect(style.lineWidth == 1)
        #expect(style.lineCap == .butt)
        #expect(style.lineJoin == .miter)
        #expect(style.miterLimit == 10)
        #expect(style.dash.isEmpty)
        #expect(style.dashPhase == 0)
    }

    @Test func `properties are mutable`() {
        var style = StrokeStyle()
        style.lineWidth = 4
        style.lineCap = .round
        style.lineJoin = .bevel
        style.miterLimit = 2
        style.dash = [3, 1]
        style.dashPhase = 0.5
        #expect(style == StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .bevel, miterLimit: 2, dash: [3, 1], dashPhase: 0.5))
        #expect(style != StrokeStyle())
    }
}
