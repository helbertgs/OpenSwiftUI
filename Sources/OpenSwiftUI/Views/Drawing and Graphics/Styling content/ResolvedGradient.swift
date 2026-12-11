//
// ResolvedGradient.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A gradient whose colors are concrete, with the one color evaluator that both backends share.
///
/// Keeping the math here, instead of in each renderer, stops CPU and GPU gradients from drifting apart.
struct ResolvedGradient: Equatable, Hashable, Sendable {
    /// The most stops a gradient keeps. A longer list is resampled into this many evenly spaced stops.
    static let maximumStopCount = 128

    /// One color stop.
    struct Stop: Equatable, Hashable, Sendable {
        /// Where the stop sits along the gradient, in `0...1`.
        var location: Double

        /// The color at that location.
        var color: Color.Resolved
    }

    /// How a gradient continues outside `0...1`.
    enum Spread: Equatable, Hashable, Sendable {
        /// The edge colors continue forever.
        case pad
        /// The gradient starts again from the first stop.
        case `repeat`
        /// The gradient runs forward, then backward.
        case mirror

        /// The spread requested by `options`. `.repeat` wins over `.mirror`.
        init(options: GraphicsContext.GradientOptions) {
            if options.contains(.repeat) {
                self = .repeat
            } else if options.contains(.mirror) {
                self = .mirror
            } else {
                self = .pad
            }
        }
    }

    /// The stops, sorted by location and clamped to `0...1`. There are at most ``maximumStopCount``.
    private(set) var stops: [Stop]

    /// Whether colors are interpolated in linear light (`.linearColor`) instead of in sRGB-encoded values.
    let interpolatesInLinearLight: Bool

    /// Creates a gradient from stops. Locations are clamped, then stops are sorted (stably) by location.
    init(stops: [Stop], interpolatesInLinearLight: Bool = false) {
        let sorted =
            stops
                .map { Stop(location: min(max($0.location.isNaN ? 0 : $0.location, 0), 1), color: $0.color) }
                .enumerated()
                .sorted { ($0.element.location, $0.offset) < ($1.element.location, $1.offset) }
                .map(\.element)
        self.interpolatesInLinearLight = interpolatesInLinearLight
        if sorted.count > ResolvedGradient.maximumStopCount {
            let full = ResolvedGradient(
                sortedStops: sorted, interpolatesInLinearLight: interpolatesInLinearLight
            )
            let count = ResolvedGradient.maximumStopCount
            self.stops = (0 ..< count).map { index in
                let t = Double(index) / Double(count - 1)
                return Stop(location: t, color: full.interpolatedColor(at: t))
            }
        } else {
            self.stops = sorted
        }
    }

    private init(sortedStops: [Stop], interpolatesInLinearLight: Bool) {
        stops = sortedStops
        self.interpolatesInLinearLight = interpolatesInLinearLight
    }

    /// Creates a gradient from a public `Gradient`, resolving its colors in `environment`.
    init(
        _ gradient: Gradient, options: GraphicsContext.GradientOptions = [],
        in environment: EnvironmentValues
    ) {
        self.init(
            stops: gradient.stops.map {
                Stop(location: $0.location, color: $0.color.resolve(in: environment))
            },
            interpolatesInLinearLight: options.contains(.linearColor)
        )
    }

    /// The color at `t` after applying `spread`, as linear components premultiplied by the opacity.
    ///
    /// With no stops the result is clear. With one stop it is that color everywhere.
    func color(at t: Double, spread: Spread = .pad) -> Color.Resolved {
        guard !stops.isEmpty else {
            return Color.Resolved(colorSpace: .sRGBLinear, red: 0, green: 0, blue: 0, opacity: 0)
        }
        var color = interpolatedColor(at: ResolvedGradient.apply(spread, to: t))
        color.linearRed *= color.opacity
        color.linearGreen *= color.opacity
        color.linearBlue *= color.opacity
        return color
    }

    /// Maps `t` into `0...1` for the spread mode.
    static func apply(_ spread: Spread, to t: Double) -> Double {
        guard t.isFinite else { return t.isNaN ? 0 : (t > 0 ? 1 : 0) }
        switch spread {
        case .pad:
            return min(max(t, 0), 1)
        case .repeat:
            return t - t.rounded(.down)
        case .mirror:
            let phase = t - 2 * (t / 2).rounded(.down) // 0..<2
            return phase <= 1 ? phase : 2 - phase
        }
    }

    /// The straight (not premultiplied) color at `t`, which must already be in `0...1`.
    private func interpolatedColor(at t: Double) -> Color.Resolved {
        guard let first = stops.first, let last = stops.last else {
            return Color.Resolved(colorSpace: .sRGBLinear, red: 0, green: 0, blue: 0, opacity: 0)
        }
        if stops.count == 1 || t <= first.location { return first.color }
        if t >= last.location { return last.color }
        var upper = 1
        while upper < stops.count - 1 && stops[upper].location < t { upper += 1 }
        let a = stops[upper - 1]
        let b = stops[upper]
        let span = b.location - a.location
        let f = span > 0 ? (t - a.location) / span : 1
        func mix(_ x: Double, _ y: Double) -> Double { x + (y - x) * f }
        let opacity = mix(a.color.opacity, b.color.opacity)
        if interpolatesInLinearLight {
            return Color.Resolved(
                colorSpace: .sRGBLinear,
                red: mix(a.color.linearRed, b.color.linearRed),
                green: mix(a.color.linearGreen, b.color.linearGreen),
                blue: mix(a.color.linearBlue, b.color.linearBlue),
                opacity: opacity
            )
        }
        return Color.Resolved(
            colorSpace: .sRGB,
            red: mix(a.color.red, b.color.red),
            green: mix(a.color.green, b.color.green),
            blue: mix(a.color.blue, b.color.blue),
            opacity: opacity
        )
    }
}
