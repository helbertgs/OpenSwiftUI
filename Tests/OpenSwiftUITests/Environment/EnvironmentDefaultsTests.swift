//
// EnvironmentDefaultsTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Testing
@testable import OpenSwiftUI

@Suite("EnvironmentDefaults")
struct EnvironmentDefaultsTests {
    @Test func contentModeAllCases() {
        #expect(ContentMode.allCases == [.fit, .fill])
    }

    @Test func displayScaleDefaultsToOne() {
        let scale: Double = EnvironmentValues().displayScale
        #expect(scale == 1)
        #expect(DisplayScaleKey.defaultValue == 1)
        #expect(EnvironmentValues().pixelLength == 1)
    }
}
