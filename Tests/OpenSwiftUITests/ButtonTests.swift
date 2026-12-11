//
// ButtonTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@MainActor
private final class Count {
    var value = 0
}

@MainActor
@Suite("Button")
struct ButtonTests {
    private func graph(_ view: some View) -> ViewGraph {
        ViewGraph(rootView: view, size: Size3D(width: 800, height: 600))
    }

    private func click(_ graph: ViewGraph, at point: Point3D) {
        graph.send(.pointerButton(button: 0, phase: .pressed, location: point, time: 0, modifiers: []))
        graph.send(.pointerButton(button: 0, phase: .released, location: point, time: 0, modifiers: []))
    }

    private func key(_ graph: ViewGraph, _ code: Int) {
        graph.send(.key(code: code, scanCode: 0, phase: .pressed, isRepeat: false, time: 0, modifiers: []))
        graph.send(.key(code: code, scanCode: 0, phase: .released, isRepeat: false, time: 0, modifiers: []))
    }

    private func button(_ count: Count) -> some View {
        Button(action: { count.value += 1 }) { Color.red.frame(width: 100, height: 40) }
    }

    @Test func `a click runs the action`() {
        let count = Count()
        let graph = graph(button(count))
        click(graph, at: Point3D(x: 400, y: 300))
        #expect(count.value == 1)
        click(graph, at: Point3D(x: 10, y: 10))
        #expect(count.value == 1)
    }

    @Test func `space and return run the action when the button has focus`() {
        let count = Count()
        let graph = graph(button(count))
        key(graph, 32)
        #expect(count.value == 0)
        key(graph, 258)
        key(graph, 32)
        key(graph, 257)
        #expect(count.value == 2)
    }

    @Test func `a click focuses the button`() {
        let count = Count()
        let graph = graph(button(count))
        click(graph, at: Point3D(x: 400, y: 300))
        key(graph, 257)
        #expect(count.value == 2)
    }

    @Test func `the title initializer makes a text button`() {
        let count = Count()
        let graph = graph(Button("Go") { count.value += 1 })
        let frame = graph.hitTestTree().root?.focusTargets().first?.frame
        #expect(frame != nil)
        if let frame { click(graph, at: Point3D(x: frame.origin.x + 1, y: frame.origin.y + 1)) }
        #expect(count.value == 1)
    }

    @Test func `tab moves from one button to the next`() {
        let first = Count(), second = Count()
        let graph = graph(VStack {
            Button(action: { first.value += 1 }) { Color.red.frame(width: 100, height: 40) }
            Button(action: { second.value += 1 }) { Color.blue.frame(width: 100, height: 40) }
        })
        key(graph, 258)
        key(graph, 258)
        key(graph, 32)
        #expect(first.value == 0)
        #expect(second.value == 1)
    }
}
