//
// FocusOrderTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@MainActor
private final class Log {
    var values: [String] = []
}

private enum Field: Hashable { case first, second, third }

@MainActor
private struct Form: View {
    let log: Log
    @FocusState var field: Field?

    var body: some View {
        log.values.append(field.map { "\($0)" } ?? "nil")
        return VStack {
            Color.red.frame(width: 100, height: 40).focused($field, equals: .first)
            Color.green.frame(width: 100, height: 40).focused($field, equals: .second)
            Color.blue.frame(width: 100, height: 40).focused($field, equals: .third)
        }
    }
}

@MainActor
@Suite("Focus order")
struct FocusOrderTests {
    private func graph(_ view: some View) -> ViewGraph {
        ViewGraph(rootView: view, size: Size3D(width: 800, height: 600))
    }

    private func key(_ graph: ViewGraph, _ code: Int, modifiers: EventModifiers = []) {
        graph.send(.key(code: code, scanCode: 0, phase: .pressed, isRepeat: false, time: 0, modifiers: modifiers))
        graph.send(.key(code: code, scanCode: 0, phase: .released, isRepeat: false, time: 0, modifiers: []))
    }

    @Test func `tab walks the focusable views in declaration order and wraps`() {
        let log = Log()
        let graph = graph(Form(log: log))
        _ = graph.hitTestTree()
        let ids = (graph.hitTestTree().root?.focusTargets() ?? []).map(\.id)
        #expect(ids.count == 3)
        #expect(graph.inputRouter.focused == nil)
        key(graph, 258)
        #expect(graph.inputRouter.focused == ids[0])
        key(graph, 258)
        #expect(graph.inputRouter.focused == ids[1])
        key(graph, 258)
        key(graph, 258)
        #expect(graph.inputRouter.focused == ids[0])
    }

    @Test func `shift tab walks backwards`() {
        let graph = graph(Form(log: Log()))
        let ids = (graph.hitTestTree().root?.focusTargets() ?? []).map(\.id)
        key(graph, 258, modifiers: .shift)
        #expect(graph.inputRouter.focused == ids[2])
        key(graph, 258, modifiers: .shift)
        #expect(graph.inputRouter.focused == ids[1])
    }

    @Test func `the focus state follows the focus`() {
        let log = Log()
        let graph = graph(Form(log: log))
        _ = graph.hitTestTree()
        key(graph, 258)
        key(graph, 258)
        _ = graph.hitTestTree()
        #expect(log.values.last == "second")
    }

    @Test func `a click on a focusable view focuses it and a click elsewhere clears the focus`() {
        let graph = graph(Form(log: Log()))
        let nodes = graph.hitTestTree().root?.focusTargets() ?? []
        let middle = Point3D(x: nodes[1].frame.origin.x + 5, y: nodes[1].frame.origin.y + 5)
        graph.send(.pointerButton(button: 0, phase: .pressed, location: middle, time: 0, modifiers: []))
        graph.send(.pointerButton(button: 0, phase: .released, location: middle, time: 0, modifiers: []))
        #expect(graph.inputRouter.focused == nodes[1].id)
        let empty = Point3D(x: 5, y: 5)
        graph.send(.pointerButton(button: 0, phase: .pressed, location: empty, time: 0, modifiers: []))
        #expect(graph.inputRouter.focused == nil)
    }

    @Test func `focusable false takes the view out of the order`() {
        let graph = graph(VStack {
            Color.red.frame(width: 50, height: 50).focusable()
            Color.red.frame(width: 50, height: 50).focusable(false)
        })
        #expect((graph.hitTestTree().root?.focusTargets() ?? []).count == 1)
    }
}
