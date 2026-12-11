//
// StateTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

/// Lets a test reach the view's state from outside the graph.
@MainActor
private final class Handle {
    var binding: Binding<Bool>?
    var evaluations = 0
}

private struct Toggler: View {
    let handle: Handle
    @State private var flag = false

    var body: some View {
        let _ = {
            handle.binding = $flag
            handle.evaluations += 1
        }()
        flag ? Color.red : Color.blue
    }
}

/// A user type that holds a `@State`, to prove the nesting works.
private struct Counter: DynamicProperty {
    @State var count = 0
}

private struct NestedState: View {
    let handle: Handle
    var counter = Counter()

    var body: some View {
        let _ = { handle.binding = Binding(get: { counter.count > 0 }, set: { counter.count = $0 ? 1 : 0 }) }()
        counter.count > 0 ? Color.red : Color.blue
    }
}

@MainActor
struct StateTests {
    private let size = Size3D(width: 10, height: 10)

    private func color(of graph: ViewGraph) -> Color.Resolved? {
        graph.updateOutputs(at: 0)
        for leaf in graph.displayList().0.leaves {
            if case let .color(color) = leaf.value { return color }
        }
        return nil
    }

    @Test func `starts with the initial value`() {
        let handle = Handle()
        let graph = ViewGraph(rootView: Toggler(handle: handle), size: size)

        #expect(color(of: graph) == .of(.blue))
        #expect(handle.binding?.wrappedValue == false)
    }

    @Test func `write outside the graph updates the view`() {
        let handle = Handle()
        let graph = ViewGraph(rootView: Toggler(handle: handle), size: size)
        _ = color(of: graph)

        handle.binding?.wrappedValue = true

        #expect(color(of: graph) == .of(.red))
    }

    @Test func `survives the struct being recreated`() {
        let handle = Handle()
        let graph = ViewGraph(rootView: Toggler(handle: handle), size: size)
        _ = color(of: graph)
        handle.binding?.wrappedValue = true
        #expect(color(of: graph) == .of(.red))

        // A brand new struct, whose initial value is `false`.
        graph.setRootView(Toggler(handle: handle))

        #expect(color(of: graph) == .of(.red), "the node's state is kept, not reset to the new struct's initial value")
        #expect(handle.binding?.wrappedValue == true)
    }

    @Test func `writing the same value does not reevaluate body`() {
        let handle = Handle()
        let graph = ViewGraph(rootView: Toggler(handle: handle), size: size)
        _ = color(of: graph)
        let before = handle.evaluations

        handle.binding?.wrappedValue = false
        _ = color(of: graph)

        #expect(handle.evaluations == before)
    }

    @Test func `each graph has its own state`() {
        let first = Handle()
        let second = Handle()
        let a = ViewGraph(rootView: Toggler(handle: first), size: size)
        let b = ViewGraph(rootView: Toggler(handle: second), size: size)
        _ = color(of: a)
        _ = color(of: b)

        first.binding?.wrappedValue = true

        #expect(color(of: a) == .of(.red))
        #expect(color(of: b) == .of(.blue), "another window of the same view type keeps its own state")
    }

    @Test func `state inside A dynamic property is found`() {
        let handle = Handle()
        let graph = ViewGraph(rootView: NestedState(handle: handle), size: size)
        #expect(color(of: graph) == .of(.blue))

        handle.binding?.wrappedValue = true

        #expect(color(of: graph) == .of(.red))
    }

    @Test func `before being attached the initial value is read and writes are ignored`() {
        let state = State(wrappedValue: 3)
        #expect(state.wrappedValue == 3)
        state.wrappedValue = 9
        #expect(state.wrappedValue == 3)
    }
}
