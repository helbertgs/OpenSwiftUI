//
// EnvironmentDefaultsTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI
import Testing

@Suite("EnvironmentDefaults")
struct EnvironmentDefaultsTests {
    @Test func `content mode all cases`() {
        #expect(ContentMode.allCases == [.fit, .fill])
    }

    @Test func `display scale defaults to one`() {
        let scale: Double = EnvironmentValues().displayScale
        #expect(scale == 1)
        #expect(DisplayScaleKey.defaultValue == 1)
        #expect(EnvironmentValues().pixelLength == 1)
    }
}
