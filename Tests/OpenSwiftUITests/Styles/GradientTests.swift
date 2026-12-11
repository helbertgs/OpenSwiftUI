//
// GradientTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI
import Testing

@Suite("Gradient")
struct GradientTests {
    @Test func `zero colors builds no stops`() {
        #expect(Gradient(colors: []).stops.isEmpty)
    }

    @Test func `one color builds one stop at zero`() {
        let gradient = Gradient(colors: [.red])
        #expect(gradient.stops.count == 1)
        #expect(gradient.stops[0].location == 0)
    }

    @Test func `two colors span the full range`() {
        #expect(Gradient(colors: [.red, .blue]).stops.map(\.location) == [0, 1])
    }

    @Test func `five colors are evenly spaced`() {
        let locations = Gradient(colors: [.red, .orange, .yellow, .green, .blue]).stops.map(\.location)
        #expect(locations == [0, 0.25, 0.5, 0.75, 1])
    }
}
