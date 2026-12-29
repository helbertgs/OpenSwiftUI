//
// Animation.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Apr 01, 2023.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// The way a value changes over time.
///
/// An animation is a ``CustomAnimation`` plus modifiers (``delay(_:)``, ``speed(_:)``, ``repeatCount(_:autoreverses:)``).
/// Use it with ``withAnimation(_:_:)`` or ``View/animation(_:value:)``.
// Description conformance added after struct definition

    let base: any CustomAnimation

    // MARK: - Constructor(s).

    /// Creates the default animation: an ease-in-out of 0.35 seconds.
    public init() {
        self.init(TimingCurveAnimation(curve: .easeInOut, duration: 0.35))
    }

    /// Creates an animation from a custom animation.
    public init(_ base: some CustomAnimation) {
        self.base = base
    }

    // MARK: - Equatable, Hashable.

    public static func == (lhs: Animation, rhs: Animation) -> Bool {
        AnyHashable(lhs.base) == AnyHashable(rhs.base)
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(AnyHashable(base))
    }

    // MARK: - Predefined animations.

    /// The default animation.
    public static let `default`: Animation = .init()

    /// An animation that changes at a constant rate, in 0.35 seconds.
    public static var linear: Animation { linear(duration: 0.35) }

    /// A spring‑based animation with the default parameters.
    public static var spring: Animation { spring() }

    /// Creates a spring animation.
    public static func spring(mass: Double = 1, stiffness: Double = 100, damping: Double = 10, initialVelocity: Double = 0) -> Animation {
        Animation(SpringAnimation(mass: mass, stiffness: stiffness, damping: damping, initialVelocity: initialVelocity))
    }


    /// An animation that changes at a constant rate over `duration` seconds.
    public static func linear(duration: Double) -> Animation {
        Animation(TimingCurveAnimation(curve: .linear, duration: duration))
    }

    /// An animation that starts slowly and speeds up, in 0.35 seconds.
    public static var easeIn: Animation { easeIn(duration: 0.35) }

    public static func easeIn(duration: Double) -> Animation {
        Animation(TimingCurveAnimation(curve: .easeIn, duration: duration))
    }

    /// An animation that starts fast and slows down, in 0.35 seconds.
    public static var easeOut: Animation { easeOut(duration: 0.35) }

    public static func easeOut(duration: Double) -> Animation {
        Animation(TimingCurveAnimation(curve: .easeOut, duration: duration))
    }

    /// An animation that starts slowly, speeds up, and slows down at the end, in 0.35 seconds.
    public static var easeInOut: Animation { easeInOut(duration: 0.35) }

    public static func easeInOut(duration: Double) -> Animation {
        Animation(TimingCurveAnimation(curve: .easeInOut, duration: duration))
    }

    /// An animation along the Bézier curve with these control points, over `duration` seconds (0.35 by default).
    public static func timingCurve(
        _ c0x: Double, _ c0y: Double, _ c1x: Double, _ c1y: Double, duration: Double = 0.35,
    ) -> Animation {
        Animation(
            TimingCurveAnimation(
                curve: .bezier(
                    startControlPoint: UnitPoint(x: c0x, y: c0y), endControlPoint: UnitPoint(x: c1x, y: c1y),
                ),
                duration: duration,
            ),
        )
    }

    /// An animation along a ``UnitCurve``, over `duration` seconds.
    public static func timingCurve(_ curve: UnitCurve, duration: Double) -> Animation {
        Animation(TimingCurveAnimation(curve: curve, duration: duration))
    }

    // MARK: - Modifying an animation.

    /// The animation, started `delay` seconds later.
    public func delay(_ delay: Double) -> Animation {
        Animation(DelayAnimation(base: self, delay: delay))
    }

    /// The animation, run at `speed` times its normal speed.
    public func speed(_ speed: Double) -> Animation {
        Animation(SpeedAnimation(base: self, speed: speed))
    }

    /// The animation, run `count` times in total, going back and forth when `autoreverses` is `true`.
    public func repeatCount(_ count: Int, autoreverses: Bool = true) -> Animation {
        Animation(RepeatAnimation(base: self, count: max(count, 1), autoreverses: autoreverses))
    }

    /// The animation, run again and again without end.
    public func repeatForever(autoreverses: Bool = true) -> Animation {
        Animation(RepeatAnimation(base: self, count: nil, autoreverses: autoreverses))
    }

    // MARK: - Running an animation.

    /// The value to show `time` seconds after the animation started, or `nil` when it has finished.
    public func animate<V: VectorArithmetic>(
        value: V, time: Double, context: inout AnimationContext<V>,
    ) -> V? {
        base.animate(value: value, time: time, context: &context)
    }

    /// The rate of change at `time`, or `nil` when the animation cannot tell.
    public func velocity<V: VectorArithmetic>(value: V, time: Double, context: AnimationContext<V>)
        -> V?
    {
        base.velocity(value: value, time: time, context: context)
    }

    /// Whether this animation may continue `previous`.
    public func shouldMerge<V: VectorArithmetic>(
        previous: Animation, value: V, time: Double, context: inout AnimationContext<V>,
    ) -> Bool {
        base.shouldMerge(previous: previous, value: value, time: time, context: &context)
    }

    /// How long the animation runs, or `nil` when it is not known or has no end.
    var duration: Double? {
        (base as? any FiniteAnimation)?.totalDuration
    }
}

extension Animation {
    struct Function {}
}

/// An animation that knows how long it runs.
protocol FiniteAnimation {
    /// The seconds the animation runs, `nil` when it never ends.
    var totalDuration: Double? { get }
}

/// A change along a ``UnitCurve`` over a fixed time.
struct TimingCurveAnimation: CustomAnimation, FiniteAnimation {
    var curve: UnitCurve
    var duration: Double

    var totalDuration: Double? { duration }

    func animate<V: VectorArithmetic>(value: V, time: Double, context _: inout AnimationContext<V>)
        -> V?
    {
        guard duration > 0, time < duration else { return nil }
        return value.scaled(by: curve.value(at: time / duration))
    }
}

/// An animation that starts after a delay: until then nothing has changed.
struct DelayAnimation: CustomAnimation, FiniteAnimation {
    var base: Animation
    var delay: Double

    var totalDuration: Double? { base.duration.map { $0 + max(delay, 0) } }

    func animate<V: VectorArithmetic>(value: V, time: Double, context: inout AnimationContext<V>)
        -> V?
    {
        let local = time - max(delay, 0)
        if local < 0 { return value.scaled(by: 0) }
        return base.animate(value: value, time: local, context: &context)
    }
}

/// An animation that runs faster or slower.
struct SpeedAnimation: CustomAnimation, FiniteAnimation {
    var base: Animation
    var speed: Double

    var totalDuration: Double? {
        guard speed > 0 else { return nil }
        return base.duration.map { $0 / speed }
    }

    func animate<V: VectorArithmetic>(value: V, time: Double, context: inout AnimationContext<V>)
        -> V?
    {
        guard speed > 0 else { return nil }
        return base.animate(value: value, time: time * speed, context: &context)
    }
}

/// An animation that runs again, from the start or backwards.
struct RepeatAnimation: CustomAnimation, FiniteAnimation {
    var base: Animation
    /// How many times it runs, or `nil` for ever.
    var count: Int?
    var autoreverses: Bool

    var totalDuration: Double? {
        guard let count, let one = base.duration else { return nil }
        return one * Double(count)
    }

    func animate<V: VectorArithmetic>(value: V, time: Double, context: inout AnimationContext<V>)
        -> V?
    {
        // Without the length of one run there is nothing to repeat: run once.
        guard let one = base.duration, one > 0 else {
            return base.animate(value: value, time: time, context: &context)
        }
        let cycle = Int((time / one).rounded(.down))
        if let count, cycle >= count { return nil }
        var local = time - Double(cycle) * one
        if autoreverses, cycle % 2 == 1 { local = one - local }
        // At the exact end of a backwards run the base animation has finished: the value is back at the start.
        return base.animate(value: value, time: local, context: &context) ?? value
    }
}
