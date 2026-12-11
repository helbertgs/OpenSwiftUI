//
// KeyDispatchTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@MainActor
private final class Keys {
    var seen: [String] = []
}

@MainActor
@Suite("Key dispatch")
struct KeyDispatchTests {
    private func graph(_ view: some View) -> ViewGraph {
        ViewGraph(rootView: view, size: Size3D(width: 800, height: 600))
    }

    private func press(_ graph: ViewGraph, _ code: Int, phase: InputEvent.ButtonPhase = .pressed, isRepeat: Bool = false, modifiers: EventModifiers = []) {
        graph.send(.key(code: code, scanCode: 0, phase: phase, isRepeat: isRepeat, time: 0, modifiers: modifiers))
    }

    private func focus(_ graph: ViewGraph) {
        press(graph, 258)
    }

    @Test func `glfw key codes map to key equivalents`() {
        #expect(KeyEquivalent(glfwKey: 32) == .space)
        #expect(KeyEquivalent(glfwKey: 257) == .return)
        #expect(KeyEquivalent(glfwKey: 65) == KeyEquivalent("a"))
        #expect(KeyEquivalent(glfwKey: 48) == KeyEquivalent("0"))
        #expect(KeyEquivalent(glfwKey: 262) == .rightArrow)
        #expect(KeyEquivalent(glfwKey: 290) == nil)
    }

    @Test func `a key goes to the focused view and nowhere else`() {
        let keys = Keys()
        let graph = graph(
            Color.red.frame(width: 50, height: 50).focusable().onKeyPress(KeyEquivalent("a")) {
                keys.seen.append("a")
                return .handled
            },
        )
        press(graph, 65)
        #expect(keys.seen.isEmpty)
        focus(graph)
        press(graph, 65)
        #expect(keys.seen == ["a"])
    }

    @Test func `a handler that ignores the key lets the ancestor see it`() {
        let keys = Keys()
        let graph = graph(
            Color.red.frame(width: 50, height: 50).focusable()
                .onKeyPress(KeyEquivalent("a")) { keys.seen.append("inner"); return .ignored }
                .onKeyPress(KeyEquivalent("a")) { keys.seen.append("outer"); return .handled },
        )
        focus(graph)
        press(graph, 65)
        #expect(keys.seen == ["inner", "outer"])
    }

    @Test func `a handled key stops there`() {
        let keys = Keys()
        let graph = graph(
            Color.red.frame(width: 50, height: 50).focusable()
                .onKeyPress(KeyEquivalent("a")) { keys.seen.append("inner"); return .handled }
                .onKeyPress(KeyEquivalent("a")) { keys.seen.append("outer"); return .handled },
        )
        focus(graph)
        press(graph, 65)
        #expect(keys.seen == ["inner"])
    }

    @Test func `phases filter down repeat and up`() {
        let keys = Keys()
        let graph = graph(
            Color.red.frame(width: 50, height: 50).focusable()
                .onKeyPress(phases: .all) { press in
                    keys.seen.append("\(press.phase.rawValue)")
                    return .handled
                },
        )
        focus(graph)
        press(graph, 65)
        press(graph, 65, isRepeat: true)
        press(graph, 65, phase: .released)
        #expect(keys.seen == ["1", "2", "4"])
    }

    @Test func `shift makes the characters capital`() {
        let keys = Keys()
        let graph = graph(
            Color.red.frame(width: 50, height: 50).focusable().onKeyPress { press in
                keys.seen.append(press.characters)
                return .handled
            },
        )
        focus(graph)
        press(graph, 65)
        press(graph, 65, modifiers: .shift)
        #expect(keys.seen == ["a", "A"])
    }

    @Test func `return runs onSubmit when no key handler took it`() {
        let keys = Keys()
        let graph = graph(
            Color.red.frame(width: 50, height: 50).focusable().onSubmit { keys.seen.append("submit") },
        )
        focus(graph)
        press(graph, 257)
        #expect(keys.seen == ["submit"])
    }

    @Test func `unknown keys are ignored`() {
        let graph = graph(Color.red.frame(width: 50, height: 50).focusable())
        press(graph, 290)
        #expect(graph.inputRouter.focused == nil)
    }
}
