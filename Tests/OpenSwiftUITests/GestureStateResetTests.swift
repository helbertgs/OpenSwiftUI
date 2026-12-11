//
// GestureStateResetTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@MainActor
private final class Seen {
    var offsets: [Double] = []
    var resets: [Bool] = []
}

@MainActor
private struct Draggable: View {
    let seen: Seen
    @GestureState var offset = 0.0

    var body: some View {
        seen.offsets.append(offset)
        return Color.red.frame(width: 200, height: 100)
            .gesture(DragGesture(minimumDistance: 1).updating($offset) { value, current, _ in
                current = value.translation.width
            })
    }
}

@MainActor
private struct WithReset: View {
    let seen: Seen
    @GestureState(wrappedValue: 5.0, reset: { _, _ in }) var value

    var body: some View {
        seen.offsets.append(value)
        return Color.red.frame(width: 200, height: 100)
            .gesture(DragGesture(minimumDistance: 1).updating($value) { drag, current, transaction in
                current = drag.translation.width
                transaction.isContinuous = true
            })
    }
}

@MainActor
@Suite("GestureState")
struct GestureStateResetTests {
    private let start = Point3D(x: 400, y: 300)

    @Test func `outside a view the state is its initial value`() {
        let state = GestureState(wrappedValue: 3.0)
        #expect(state.wrappedValue == 3)
        state.set(9, transaction: Transaction())
        state.reset()
        #expect(state.wrappedValue == 3)
    }

    @Test func `the state follows the drag and goes back to the initial value on release`() {
        let seen = Seen()
        let graph = ViewGraph(rootView: Draggable(seen: seen), size: Size3D(width: 800, height: 600))
        _ = graph.hitTestTree()
        graph.send(.pointerButton(button: 0, phase: .pressed, location: start, time: 0, modifiers: []))
        graph.send(.pointerMoved(location: Point3D(x: 430, y: 300), time: 0.1, modifiers: []))
        _ = graph.hitTestTree()
        #expect(seen.offsets.last == 30)
        graph.send(.pointerButton(button: 0, phase: .released, location: Point3D(x: 430, y: 300), time: 0.2, modifiers: []))
        _ = graph.hitTestTree()
        #expect(seen.offsets.last == 0)
    }

    @Test func `a drag that loses to a high priority gesture never moves the state`() {
        let seen = Seen()
        let graph = ViewGraph(
            rootView: Draggable(seen: seen).padding(100).highPriorityGesture(DragGesture(minimumDistance: 1)),
            size: Size3D(width: 800, height: 600),
        )
        _ = graph.hitTestTree()
        graph.send(.pointerButton(button: 0, phase: .pressed, location: start, time: 0, modifiers: []))
        graph.send(.pointerMoved(location: Point3D(x: 430, y: 300), time: 0.1, modifiers: []))
        _ = graph.hitTestTree()
        #expect(seen.offsets.allSatisfy { $0 == 0 })
    }

    @Test func `a reset closure is accepted and the state still goes back`() {
        let seen = Seen()
        let graph = ViewGraph(rootView: WithReset(seen: seen), size: Size3D(width: 800, height: 600))
        _ = graph.hitTestTree()
        graph.send(.pointerButton(button: 0, phase: .pressed, location: start, time: 0, modifiers: []))
        graph.send(.pointerMoved(location: Point3D(x: 420, y: 300), time: 0.1, modifiers: []))
        _ = graph.hitTestTree()
        #expect(seen.offsets.last == 20)
        graph.send(.pointerButton(button: 0, phase: .released, location: Point3D(x: 420, y: 300), time: 0.2, modifiers: []))
        _ = graph.hitTestTree()
        #expect(seen.offsets.last == 5)
    }
}
