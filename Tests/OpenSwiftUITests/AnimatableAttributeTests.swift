//
// AnimatableAttributeTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@MainActor
@Suite("AnimatableAttribute")
struct AnimatableAttributeTests {
    @MainActor private struct Rig {
        let graph = Graph()
        let target: Attribute<Double>
        let transaction: Attribute<Transaction>
        let value: Attribute<Double>

        init(initial: Double = 0) {
            target = graph.input(name: "target", initial)
            transaction = graph.input(name: "transaction", Transaction())
            value = graph.animatable(target: target, transaction: transaction)
        }

        func change(to newValue: Double, animation: Animation?, disables: Bool = false) {
            var tx = Transaction(animation: animation)
            tx.disablesAnimations = disables
            transaction.wrappedValue = tx
            target.wrappedValue = newValue
        }
    }

    @Test func `starts at the target`() {
        let rig = Rig(initial: 7)
        #expect(rig.value.wrappedValue == 7)
        #expect(rig.graph.nextUpdate == nil)
    }

    @Test func `without an animation the value follows at once`() {
        let rig = Rig()
        _ = rig.value.wrappedValue
        rig.change(to: 40, animation: nil)
        #expect(rig.value.wrappedValue == 40)
        #expect(rig.graph.nextUpdate == nil)
    }

    @Test func `an animation interpolates frame by frame and ends`() {
        let rig = Rig()
        rig.graph.setTime(0)
        _ = rig.value.wrappedValue
        rig.change(to: 100, animation: .linear(duration: 1))
        #expect(rig.value.wrappedValue == 0)
        #expect(rig.graph.nextUpdate != nil)

        rig.graph.setTime(0.5)
        #expect(rig.value.wrappedValue == 50)

        rig.graph.setTime(0.75)
        #expect(rig.value.wrappedValue == 75)

        rig.graph.setTime(1)
        #expect(rig.value.wrappedValue == 100)
        // It ended: no deadline, so the loop can sleep.
        #expect(rig.graph.nextUpdate == nil)
    }

    @Test func `disables animations makes the change immediate`() {
        let rig = Rig()
        _ = rig.value.wrappedValue
        rig.change(to: 30, animation: .linear(duration: 1), disables: true)
        #expect(rig.value.wrappedValue == 30)
        #expect(rig.graph.nextUpdate == nil)
    }

    @Test func `a retarget continues from the value being shown`() {
        let rig = Rig()
        rig.graph.setTime(0)
        _ = rig.value.wrappedValue
        rig.change(to: 100, animation: .linear(duration: 1))
        _ = rig.value.wrappedValue
        rig.graph.setTime(0.5)
        #expect(rig.value.wrappedValue == 50)

        rig.change(to: 0, animation: .linear(duration: 1))
        #expect(rig.value.wrappedValue == 50)
        rig.graph.setTime(1)
        #expect(rig.value.wrappedValue == 25)
        rig.graph.setTime(1.5)
        #expect(rig.value.wrappedValue == 0)
    }

    @Test func `a non animated change ends A running animation`() {
        let rig = Rig()
        rig.graph.setTime(0)
        _ = rig.value.wrappedValue
        rig.change(to: 100, animation: .linear(duration: 1))
        _ = rig.value.wrappedValue
        rig.graph.setTime(0.5)
        _ = rig.value.wrappedValue

        rig.change(to: 10, animation: nil)
        #expect(rig.value.wrappedValue == 10)
        #expect(rig.graph.nextUpdate == nil)
    }

    @Test func `an open spatial value animates`() {
        let graph = Graph()
        let target = graph.input(name: "target", Size3D(width: 0, height: 0, depth: 0))
        let transaction = graph.input(name: "transaction", Transaction())
        let value = graph.animatable(target: target, transaction: transaction)
        graph.setTime(0)
        _ = value.wrappedValue
        transaction.wrappedValue = Transaction(animation: .linear(duration: 2))
        target.wrappedValue = Size3D(width: 10, height: 20, depth: 0)
        _ = value.wrappedValue
        graph.setTime(1)
        #expect(value.wrappedValue == Size3D(width: 5, height: 10, depth: 0))
    }
}
