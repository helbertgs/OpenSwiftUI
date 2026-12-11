//
// PixelComparison.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

/// The outcome of comparing two RGBA8 buffers.
struct PixelComparisonReport: Equatable, CustomStringConvertible {
    /// The two buffers do not both hold `width * height * 4` bytes.
    var sizeMismatch: Bool = false

    /// The largest absolute difference of any channel, in 1/255 steps.
    var maxChannelDifference: Int = 0

    /// How many pixels have a channel difference larger than the tolerance.
    var differingPixelCount: Int = 0

    /// The first pixel (row-major) that exceeds the tolerance.
    var firstDifference: (x: Int, y: Int)?

    /// The tolerance used, in 1/255 steps.
    var tolerance: Int = 0

    /// Whether the buffers match within the tolerance.
    var isMatch: Bool { !sizeMismatch && differingPixelCount == 0 }

    static func == (lhs: PixelComparisonReport, rhs: PixelComparisonReport) -> Bool {
        lhs.sizeMismatch == rhs.sizeMismatch
            && lhs.maxChannelDifference == rhs.maxChannelDifference
            && lhs.differingPixelCount == rhs.differingPixelCount
            && lhs.firstDifference?.x == rhs.firstDifference?.x
            && lhs.firstDifference?.y == rhs.firstDifference?.y
            && lhs.tolerance == rhs.tolerance
    }

    var description: String {
        if sizeMismatch { return "pixel buffers have different sizes" }
        if isMatch { return "match (max difference \(maxChannelDifference)/255, tolerance \(tolerance))" }
        let first = firstDifference.map { "(\($0.x), \($0.y))" } ?? "none"
        return "\(differingPixelCount) pixels differ; max channel difference \(maxChannelDifference)/255 "
            + "exceeds tolerance \(tolerance); first at \(first)"
    }
}

enum PixelComparison {
    /// Compares two RGBA8 buffers (top row first) of `width * height` pixels.
    ///
    /// - Parameter tolerance: The largest accepted channel difference, in 1/255 steps.
    static func compare(
        _ a: [UInt8], _ b: [UInt8], width: Int, height: Int, tolerance: Int = 0,
    ) -> PixelComparisonReport {
        var report = PixelComparisonReport()
        report.tolerance = tolerance
        let expected = width * height * 4
        guard width > 0, height > 0, a.count == expected, b.count == expected else {
            report.sizeMismatch = true
            return report
        }
        for pixel in 0 ..< (width * height) {
            var worst = 0
            for channel in 0 ..< 4 {
                let i = pixel * 4 + channel
                worst = max(worst, abs(Int(a[i]) - Int(b[i])))
            }
            report.maxChannelDifference = max(report.maxChannelDifference, worst)
            if worst > tolerance {
                report.differingPixelCount += 1
                if report.firstDifference == nil {
                    report.firstDifference = (pixel % width, pixel / width)
                }
            }
        }
        return report
    }
}
