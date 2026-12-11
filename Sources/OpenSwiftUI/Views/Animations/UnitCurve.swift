//
// UnitCurve.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A function that maps the progress of an animation, from 0 to 1, to the fraction of the change that has happened.
///
/// A curve starts at 0 and ends at 1. The ones here are cubic Béziers through (0, 0) and (1, 1) with two control points,
/// the same family CSS and SwiftUI use.
public struct UnitCurve: Hashable, Sendable {
    // The control points of the Bézier: (c0x, c0y) and (c1x, c1y).
    private let c0x: Double
    private let c0y: Double
    private let c1x: Double
    private let c1y: Double

    /// Creates a curve from the two control points of a cubic Bézier that runs from (0, 0) to (1, 1).
    public static func bezier(startControlPoint: UnitPoint, endControlPoint: UnitPoint) -> UnitCurve {
        UnitCurve(
            c0x: startControlPoint.x, c0y: startControlPoint.y, c1x: endControlPoint.x,
            c1y: endControlPoint.y,
        )
    }

    /// The progress at a constant rate.
    public static let linear = UnitCurve(c0x: 0, c0y: 0, c1x: 1, c1y: 1)

    /// Starts slowly and speeds up.
    public static let easeIn = UnitCurve(c0x: 0.42, c0y: 0, c1x: 1, c1y: 1)

    /// Starts fast and slows down.
    public static let easeOut = UnitCurve(c0x: 0, c0y: 0, c1x: 0.58, c1y: 1)

    /// Starts slowly, speeds up, and slows down at the end.
    public static let easeInOut = UnitCurve(c0x: 0.42, c0y: 0, c1x: 0.58, c1y: 1)

    private static func coordinate(_ s: Double, _ p1: Double, _ p2: Double) -> Double {
        let u = 1 - s
        return 3 * u * u * s * p1 + 3 * u * s * s * p2 + s * s * s
    }

    private static func slope(_ s: Double, _ p1: Double, _ p2: Double) -> Double {
        let u = 1 - s
        return 3 * u * u * p1 + 6 * u * s * (p2 - p1) + 3 * s * s * (1 - p2)
    }

    /// The fraction of the change at `time`, a progress from 0 to 1. Outside that range the curve is clamped to 0 and 1.
    public func value(at time: Double) -> Double {
        if time <= 0 { return 0 }
        if time >= 1 { return 1 }
        if c0x == c0y, c1x == c1y { return time }
        // Solve x(s) = time for the Bézier parameter s: Newton's method, then bisection when the slope is too flat.
        var s = time
        for _ in 0 ..< 8 {
            let error = Self.coordinate(s, c0x, c1x) - time
            if abs(error) < 1e-9 { return Self.coordinate(s, c0y, c1y) }
            let slope = Self.slope(s, c0x, c1x)
            if abs(slope) < 1e-6 { break }
            s -= error / slope
        }
        var low = 0.0
        var high = 1.0
        s = time
        for _ in 0 ..< 60 {
            let x = Self.coordinate(s, c0x, c1x)
            if abs(x - time) < 1e-9 { break }
            if x < time { low = s } else { high = s }
            s = (low + high) / 2
        }
        return Self.coordinate(s, c0y, c1y)
    }
}
