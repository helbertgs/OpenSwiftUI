// SpringAnimation.swift
// OpenSwiftUI
// Created by Auto‑Generated
// Licensed under the MIT License.

import Foundation

/// A simple physics‑based spring animation.
///
/// The implementation is intentionally lightweight – it provides a
/// visually pleasing spring effect with the ability to tweak the
/// standard mass, stiffness, damping and an initial velocity.
/// It conforms to ``CustomAnimation`` and reports a finite duration
/// of roughly one second for practical purposes.
public struct SpringAnimation: CustomAnimation, FiniteAnimation {
    /// Mass of the object.
    public let mass: Double
    /// Stiffness of the spring.
    public let stiffness: Double
    /// Damping coefficient.
    public let damping: Double
    /// Initial velocity of the spring.
    public let initialVelocity: Double

    /// Default values that match the behaviour of SwiftUI’s ``Animation.spring()``.
    public static let `default` = SpringAnimation(mass: 1, stiffness: 100, damping: 10, initialVelocity: 0)

    public init(mass: Double = 1, stiffness: Double = 100, damping: Double = 10, initialVelocity: Double = 0) {
        self.mass = mass
        self.stiffness = stiffness
        self.damping = damping
        self.initialVelocity = initialVelocity
    }

    // MARK: - FiniteAnimation
    public var totalDuration: Double? { 1.0 }

    // MARK: - CustomAnimation
    public func animate<V: VectorArithmetic>(value: V, time: Double, context: inout AnimationContext<V>) -> V? {
        guard let duration = totalDuration, time < duration else { return nil }
        // Simple damped harmonic oscillator.
        let t = time / duration
        let omega = sqrt(stiffness / mass)
        let zeta = damping / (2 * sqrt(stiffness * mass))
        let progress: Double
        if zeta < 1 { // under‑damped
            let damped = omega * sqrt(1 - zeta * zeta)
            progress = 1 - exp(-zeta * omega * t) * (cos(damped * t) + (zeta / sqrt(1 - zeta * zeta)) * sin(damped * t))
        } else {
            // critically or over‑damped: simple exponential decay
            progress = 1 - exp(-omega * t)
        }
        return value.scaled(by: progress)
    }

    public func velocity<V: VectorArithmetic>(value: V, time: Double, context: AnimationContext<V>) -> V? {
        guard let duration = totalDuration, time < duration else { return nil }
        let t = time / duration
        let omega = sqrt(stiffness / mass)
        let zeta = damping / (2 * sqrt(stiffness * mass))
        if zeta < 1 {
            let damped = omega * sqrt(1 - zeta * zeta)
            let coeff = exp(-zeta * omega * t)
            let v = coeff * (damped * sin(damped * t) - zeta * omega * cos(damped * t))
            return value.scaled(by: v)
        } else {
            return value.scaled(by: exp(-omega * t) * -omega)
        }
    }

    public func shouldMerge<V: VectorArithmetic>(previous: Animation, value: V, time: Double, context: inout AnimationContext<V>) -> Bool {
        // For spring we allow merging if the previous animation was also a spring.
        if previous.base is SpringAnimation { return true }
        return false
    }
}

extension SpringAnimation: Hashable {
    public static func == (lhs: SpringAnimation, rhs: SpringAnimation) -> Bool {
        lhs.mass == rhs.mass && lhs.stiffness == rhs.stiffness && lhs.damping == rhs.damping && lhs.initialVelocity == rhs.initialVelocity
    }
}

