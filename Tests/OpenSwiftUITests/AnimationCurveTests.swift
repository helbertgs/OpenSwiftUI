//
// AnimationCurveTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI
import Testing

@Suite("Animation curves")
struct AnimationCurveTests {
    private func animate(_ animation: Animation, at time: Double, of value: Double = 100) -> Double? {
        var context = AnimationContext<Double>()
        return animation.animate(value: value, time: time, context: &context)
    }

    // MARK: UnitCurve

    @Test func `every curve starts at zero and ends at one`() {
        for curve in [UnitCurve.linear, .easeIn, .easeOut, .easeInOut] {
            #expect(curve.value(at: 0) == 0)
            #expect(curve.value(at: 1) == 1)
            #expect(curve.value(at: -1) == 0)
            #expect(curve.value(at: 2) == 1)
        }
    }

    @Test(arguments: [
        (0.25, 0.093465, 0.378138, 0.129162),
        (0.5, 0.315357, 0.684643, 0.5),
        (0.75, 0.621862, 0.906535, 0.870838),
    ])
    func `known values of the bezier curves`(t: Double, easeIn: Double, easeOut: Double, easeInOut: Double) {
        #expect(abs(UnitCurve.easeIn.value(at: t) - easeIn) < 1e-5)
        #expect(abs(UnitCurve.easeOut.value(at: t) - easeOut) < 1e-5)
        #expect(abs(UnitCurve.easeInOut.value(at: t) - easeInOut) < 1e-5)
    }

    @Test func `linear is the identity`() {
        for t in stride(from: 0.0, through: 1.0, by: 0.1) { #expect(UnitCurve.linear.value(at: t) == t) }
    }

    @Test func `curves are monotonic`() {
        for curve in [UnitCurve.easeIn, .easeOut, .easeInOut] {
            var last = 0.0
            for i in 1 ... 100 {
                let v = curve.value(at: Double(i) / 100)
                #expect(v >= last)
                last = v
            }
        }
    }

    // MARK: Animation

    @Test func `linear moves at A constant rate and ends`() {
        let animation = Animation.linear(duration: 2)
        #expect(animate(animation, at: 0) == 0)
        #expect(animate(animation, at: 0.5) == 25)
        #expect(animate(animation, at: 1) == 50)
        #expect(animate(animation, at: 2) == nil)
        #expect(animate(animation, at: 3) == nil)
    }

    @Test func `the default animation is an ease in out of thirty five hundredths`() throws {
        let half = animate(.default, at: 0.175)
        #expect(try half != nil && abs(#require(half) - 50) < 1e-6)
        #expect(animate(.default, at: 0.35) == nil)
        #expect(Animation.default == Animation.easeInOut)
    }

    @Test func `ease in out at A quarter is known`() throws {
        let value = try #require(animate(.easeInOut(duration: 1), at: 0.25))
        #expect(abs(value - 12.9162) < 1e-3)
    }

    @Test func `timing curve with the ease in control points matches ease in`() throws {
        let custom = try #require(animate(.timingCurve(0.42, 0, 1, 1, duration: 1), at: 0.5))
        let ease = try #require(animate(.easeIn(duration: 1), at: 0.5))
        #expect(abs(custom - ease) < 1e-9)
    }

    @Test func `a zero duration animation ends at once`() {
        #expect(animate(.linear(duration: 0), at: 0) == nil)
    }

    // MARK: Modifiers

    @Test func `delay holds the start for the delay`() {
        let animation = Animation.linear(duration: 1).delay(0.5)
        #expect(animate(animation, at: 0.25) == 0)
        #expect(animate(animation, at: 1) == 50)
        #expect(animate(animation, at: 1.5) == nil)
    }

    @Test func `speed shortens the animation`() {
        let animation = Animation.linear(duration: 2).speed(2)
        #expect(animate(animation, at: 0.5) == 50)
        #expect(animate(animation, at: 1) == nil)
    }

    @Test func `repeat count runs the animation that many times`() {
        let animation = Animation.linear(duration: 1).repeatCount(2, autoreverses: false)
        #expect(animate(animation, at: 0.5) == 50)
        #expect(animate(animation, at: 1.5) == 50)
        #expect(animate(animation, at: 2) == nil)
    }

    @Test func `autoreverses goes backwards`() {
        let animation = Animation.linear(duration: 1).repeatCount(2, autoreverses: true)
        #expect(animate(animation, at: 0.25) == 25)
        #expect(animate(animation, at: 1.25) == 75)
        #expect(animate(animation, at: 2) == nil)
    }

    @Test func `repeat forever never ends`() {
        let animation = Animation.linear(duration: 1).repeatForever(autoreverses: false)
        #expect(animate(animation, at: 1000.5) == 50)
    }

    @Test func `animations compare by their definition`() {
        #expect(Animation.linear(duration: 1) == Animation.linear(duration: 1))
        #expect(Animation.linear(duration: 1) != Animation.linear(duration: 2))
        #expect(Animation.linear != Animation.easeIn)
        #expect(Animation.linear.delay(1) != Animation.linear)
    }

    // MARK: Custom animations

    struct Snap: CustomAnimation {
        func animate<V: VectorArithmetic>(value: V, time: Double, context _: inout AnimationContext<V>) -> V? {
            time < 1 ? value.scaled(by: 0.5) : nil
        }
    }

    @Test func `a custom animation runs through animation`() {
        let animation = Animation(Snap())
        #expect(animate(animation, at: 0.5) == 50)
        #expect(animate(animation, at: 1) == nil)
        #expect(animation == Animation(Snap()))
    }

    @Test func `a custom animation has default velocity and merge`() {
        var context = AnimationContext<Double>()
        let animation = Animation(Snap())
        #expect(animation.velocity(value: 1.0, time: 0, context: context) == nil)
        #expect(!animation.shouldMerge(previous: .default, value: 1.0, time: 0, context: &context))
    }

    @Test func `the state of A context keeps values by key`() {
        struct Count: AnimationStateKey { static let defaultValue = 0 }
        var context = AnimationContext<Double>()
        #expect(context.state[Count.self] == 0)
        context.state[Count.self] = 4
        #expect(context.state[Count.self] == 4)
    }
}
