//
// CustomAnimation.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A key for a value an animation keeps between frames, in ``AnimationState``.
public protocol AnimationStateKey {
    associatedtype Value
    static var defaultValue: Value { get }
}

/// What a custom animation remembers between calls to ``CustomAnimation/animate(value:time:context:)``.
public struct AnimationState<Value: VectorArithmetic> {
    var storage = PropertyList()

    /// Creates an empty state.
    public init() {}

    /// Reads and writes a value of the state by its key.
    public subscript<K: AnimationStateKey>(_: K.Type) -> K.Value {
        get { storage[AnimationStateBox<K>.self] ?? K.defaultValue }
        set { storage[AnimationStateBox<K>.self] = newValue }
    }
}

private enum AnimationStateBox<K: AnimationStateKey>: PropertyListKey {
    static var defaultValue: K.Value? { nil }
}

/// The context a custom animation is given: its state and the environment of the view it animates.
public struct AnimationContext<Value: VectorArithmetic> {
    /// The state the animation keeps for the property it animates.
    public var state: AnimationState<Value>

    /// Whether the animation is logically complete while it still draws frames: set it when the value has reached its target
    /// but the animation goes on, as a bouncing spring does.
    public var isLogicallyComplete: Bool

    /// The environment of the view the animation runs in.
    public var environment: EnvironmentValues

    /// Creates a context.
    public init(
        state: AnimationState<Value> = AnimationState(), isLogicallyComplete: Bool = false,
        environment: EnvironmentValues = EnvironmentValues(),
    ) {
        self.state = state
        self.isLogicallyComplete = isLogicallyComplete
        self.environment = environment
    }
}

/// A type that defines how an animation changes a value over time.
///
/// Implement ``animate(value:time:context:)`` to return the value to show at `time`; return `nil` when the animation has ended.
/// The `value` is the whole change, so `value.scaled(by: progress)` is the part of it that has happened.
public protocol CustomAnimation: Hashable, Sendable {
    /// The value to show `time` seconds after the animation started, or `nil` when it has finished.
    func animate<V: VectorArithmetic>(value: V, time: Double, context: inout AnimationContext<V>)
        -> V?

    /// The rate of change at `time`, or `nil` when the animation cannot tell.
    func velocity<V: VectorArithmetic>(value: V, time: Double, context: AnimationContext<V>) -> V?

    /// Whether a new animation of the same property may continue this one (`previous` is the running one).
    func shouldMerge<V: VectorArithmetic>(
        previous: Animation, value: V, time: Double, context: inout AnimationContext<V>,
    ) -> Bool
}

public extension CustomAnimation {
    func velocity<V: VectorArithmetic>(value _: V, time _: Double, context _: AnimationContext<V>)
        -> V?
    {
        nil
    }

    func shouldMerge<V: VectorArithmetic>(
        previous _: Animation, value _: V, time _: Double, context _: inout AnimationContext<V>,
    ) -> Bool {
        false
    }
}
