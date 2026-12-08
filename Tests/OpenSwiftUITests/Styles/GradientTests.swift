//
// GradientTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Testing
@testable import OpenSwiftUI

@Suite("Gradient")
struct GradientTests {
    @Test func zeroColorsBuildsNoStops() {
        #expect(Gradient(colors: []).stops.isEmpty)
    }

    @Test func oneColorBuildsOneStopAtZero() {
        let gradient = Gradient(colors: [.red])
        #expect(gradient.stops.count == 1)
        #expect(gradient.stops[0].location == 0)
    }

    @Test func twoColorsSpanTheFullRange() {
        #expect(Gradient(colors: [.red, .blue]).stops.map(\.location) == [0, 1])
    }

    @Test func fiveColorsAreEvenlySpaced() {
        let locations = Gradient(colors: [.red, .orange, .yellow, .green, .blue]).stops.map(\.location)
        #expect(locations == [0, 0.25, 0.5, 0.75, 1])
    }
}
