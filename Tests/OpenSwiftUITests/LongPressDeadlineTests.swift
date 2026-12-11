//
// LongPressDeadlineTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@MainActor
@Suite("Long press deadlines")
struct LongPressDeadlineTests {
    private let inside = Point3D(x: 400, y: 300)

    private func make(_ clock: Clock, _ view: some View) -> ViewGraph {
        let graph = ViewGraph(rootView: view, size: Size3D(width: 800, height: 600))
        graph.inputRouter.clock = { clock.now }
        return graph
    }

    @MainActor
    final class Clock { var now = 100.0 }

    @Test func `the deadline is the press time plus the minimum duration`() {
        let clock = Clock()
        let graph = make(clock, Color.red.frame(width: 200, height: 100).onLongPressGesture(minimumDuration: 0.5) {})
        #expect(graph.inputRouter.secondsUntilDeadline == nil)
        graph.send(.pointerButton(button: 0, phase: .pressed, location: inside, time: 0, modifiers: []))
        let seconds = graph.inputRouter.secondsUntilDeadline
        #expect(seconds != nil && abs(seconds! - 0.5) < 0.0001)
    }

    @Test func `a tick after the duration ends the long press while the button is still down`() {
        let clock = Clock()
        var fired = 0
        let graph = make(clock, Color.red.frame(width: 200, height: 100).onLongPressGesture(minimumDuration: 0.5) { fired += 1 })
        graph.send(.pointerButton(button: 0, phase: .pressed, location: inside, time: 0, modifiers: []))
        clock.now = 100.3
        graph.inputRouter.tick()
        #expect(fired == 0)
        clock.now = 100.6
        graph.inputRouter.tick()
        #expect(fired == 1)
        graph.send(.pointerButton(button: 0, phase: .released, location: inside, time: 1, modifiers: []))
        #expect(fired == 1)
    }

    @Test func `releasing before the duration does not fire`() {
        let clock = Clock()
        var fired = 0
        let graph = make(clock, Color.red.frame(width: 200, height: 100).onLongPressGesture(minimumDuration: 0.5) { fired += 1 })
        graph.send(.pointerButton(button: 0, phase: .pressed, location: inside, time: 0, modifiers: []))
        clock.now = 100.2
        graph.send(.pointerButton(button: 0, phase: .released, location: inside, time: 0.2, modifiers: []))
        #expect(fired == 0)
        #expect(graph.inputRouter.secondsUntilDeadline == nil)
    }

    @Test func `moving farther than the maximum distance fails the long press`() {
        let clock = Clock()
        var fired = 0
        let graph = make(clock, Color.red.frame(width: 200, height: 100).onLongPressGesture(minimumDuration: 0.5, maximumDistance: 5) { fired += 1 })
        graph.send(.pointerButton(button: 0, phase: .pressed, location: inside, time: 0, modifiers: []))
        graph.send(.pointerMoved(location: Point3D(x: 430, y: 300), time: 0.1, modifiers: []))
        clock.now = 101
        graph.inputRouter.tick()
        #expect(fired == 0)
    }

    @Test func `onPressingChanged reports the press and the end`() {
        let clock = Clock()
        var states: [Bool] = []
        let graph = make(clock, Color.red.frame(width: 200, height: 100).onLongPressGesture(minimumDuration: 0.5, perform: {}, onPressingChanged: { states.append($0) }))
        graph.send(.pointerButton(button: 0, phase: .pressed, location: inside, time: 0, modifiers: []))
        clock.now = 100.6
        graph.inputRouter.tick()
        #expect(states == [true, false])
    }
}
