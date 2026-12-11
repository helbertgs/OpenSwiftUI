//
// Graph+Animatable.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

/// What the rule of ``Graph/animatable(name:target:transaction:)`` keeps between evaluations.
struct AnimatableState<V: VectorArithmetic> {
    var current: V?
    var from: V?
    var to: V?
    var start = 0.0
    var animation: Animation?
    var context = AnimationContext<V>()
}

extension Graph {
    /// The seconds between two frames the animation asks for while it runs: it ends up paced by the swap interval.
    static let animationFrameInterval = 1.0 / 60.0

    /// An attribute that follows `target` and, when the transaction carries an animation, takes its time getting there.
    ///
    /// It is a stateful rule: it keeps where the change started (`from`), where it goes (`to`), when it started, the animation
    /// and its context. At every evaluation it reads the clock and the target:
    /// - when the target changed and the transaction has an animation (and does not disable animations), a change starts
    ///   from the value being shown now, so a retarget does not jump;
    /// - when the target changed without an animation, the value follows at once and a running animation ends;
    /// - while an animation runs, the value is `from + animation(to - from)` and the rule asks to run again one frame later;
    ///   when the animation ends, the value is `to` and the rule asks for nothing, so the loop can sleep.
    func animatable<V: VectorArithmetic & Equatable>(
        name: String? = nil, target: Attribute<V>, transaction: Attribute<Transaction>,
    ) -> Attribute<V> {
        let state = statefulRule(
            name: name.map { "\($0) state" } ?? "animatable state \(V.self)",
            initial: AnimatableState<V>(),
        ) { context in
            let (value, changed) = context.changedValue(of: target)
            let now = context.time
            if changed {
                let transaction = transaction.wrappedValue
                if let animation = transaction.animation, !transaction.disablesAnimations,
                   let shown = context.value.current
                {
                    context.value.from = shown
                    context.value.to = value
                    context.value.start = now
                    context.value.animation = animation
                    context.value.context = AnimationContext()
                } else {
                    context.value.current = value
                    context.value.from = nil
                    context.value.to = nil
                    context.value.animation = nil
                    return
                }
            }
            guard let animation = context.value.animation, let from = context.value.from,
                  let to = context.value.to
            else {
                if context.value.current == nil { context.value.current = value }
                return
            }
            var animationContext = context.value.context
            if let progressed = animation.animate(
                value: to - from, time: now - context.value.start, context: &animationContext,
            ) {
                context.value.current = from + progressed
                context.value.context = animationContext
                context.requestUpdate(at: now + Graph.animationFrameInterval)
            } else {
                context.value.current = to
                context.value.animation = nil
                context.value.from = nil
                context.value.to = nil
            }
        }
        return rule(name: name ?? "animatable \(V.self)") {
            state.wrappedValue.current ?? target.wrappedValue
        }
    }
}
