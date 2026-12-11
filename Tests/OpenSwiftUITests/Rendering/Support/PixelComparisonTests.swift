//
// PixelComparisonTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Testing

@Suite("PixelComparison")
struct PixelComparisonTests {
    static let base = [UInt8](repeating: 100, count: 3 * 2 * 4)

    @Test func `identical buffers match`() {
        let report = PixelComparison.compare(Self.base, Self.base, width: 3, height: 2)
        #expect(report.isMatch)
        #expect(report.maxChannelDifference == 0)
        #expect(report.differingPixelCount == 0)
        #expect(report.firstDifference == nil)
    }

    @Test func `difference of two fails at tolerance one and passes at two`() {
        var other = Self.base
        other[(1 * 3 + 2) * 4 + 1] += 2 // pixel (2, 1), green channel
        let strict = PixelComparison.compare(Self.base, other, width: 3, height: 2, tolerance: 1)
        #expect(!strict.isMatch)
        #expect(strict.maxChannelDifference == 2)
        #expect(strict.differingPixelCount == 1)
        #expect(strict.firstDifference?.x == 2 && strict.firstDifference?.y == 1)
        #expect(strict.description.contains("(2, 1)"))
        let loose = PixelComparison.compare(Self.base, other, width: 3, height: 2, tolerance: 2)
        #expect(loose.isMatch)
        #expect(loose.maxChannelDifference == 2)
    }

    @Test func `size mismatch is reported`() {
        let short = Array(Self.base.dropLast())
        let report = PixelComparison.compare(Self.base, short, width: 3, height: 2)
        #expect(report.sizeMismatch)
        #expect(!report.isMatch)
        #expect(report.description.contains("different sizes"))
    }
}
