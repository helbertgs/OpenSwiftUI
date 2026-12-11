//
// ObservableObjectTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenCombine
import OpenSpatial
@testable import OpenSwiftUI
import Testing

@MainActor
private final class Model: OpenCombine.ObservableObject {
    nonisolated(unsafe) static var created = 0
    @OpenCombine.Published var count = 0
    init() { Self.created += 1 }
}

@MainActor
private final class Spy {
    var model: Model?
}

private struct Owner: View {
    let spy: Spy
    @StateObject private var model = Model()

    var body: some View {
        let _ = { spy.model = model }()
        model.count > 0 ? Color.red : Color.blue
    }
}

private struct Observer: View {
    @ObservedObject var model: Model

    var body: some View {
        model.count > 0 ? Color.red : Color.blue
    }
}

private struct Reader: View {
    @EnvironmentObject var model: Model

    var body: some View {
        model.count > 0 ? Color.red : Color.blue
    }
}

@MainActor
struct ObservableObjectTests {
    private let size = Size3D(width: 10, height: 10)

    private func color(of graph: ViewGraph) -> Color.Resolved? {
        graph.updateOutputs(at: 0)
        for leaf in graph.displayList().0.leaves {
            if case let .color(color) = leaf.value { return color }
        }
        return nil
    }

    // MARK: StateObject

    @Test func `state object is created once per node`() {
        Model.created = 0
        let spy = Spy()
        let graph = ViewGraph(rootView: Owner(spy: spy), size: size)
        _ = color(of: graph)
        let first = spy.model

        graph.setRootView(Owner(spy: spy))
        _ = color(of: graph)

        #expect(Model.created == 1, "the autoclosure runs once, not for every struct")
        #expect(spy.model === first)
    }

    @Test func `state object updates the view when it changes`() {
        let spy = Spy()
        let graph = ViewGraph(rootView: Owner(spy: spy), size: size)
        #expect(color(of: graph) == .of(.blue))

        spy.model?.count = 1

        #expect(color(of: graph) == .of(.red))
    }

    // MARK: ObservedObject

    @Test func `observed object updates the view when it changes`() {
        let model = Model()
        let graph = ViewGraph(rootView: Observer(model: model), size: size)
        #expect(color(of: graph) == .of(.blue))

        model.count = 1

        #expect(color(of: graph) == .of(.red))
    }

    @Test func `observed object resubscribes when handed another object`() {
        let first = Model()
        let second = Model()
        let graph = ViewGraph(rootView: Observer(model: first), size: size)
        _ = color(of: graph)
        graph.setRootView(Observer(model: second))
        #expect(color(of: graph) == .of(.blue))

        first.count = 1
        #expect(color(of: graph) == .of(.blue), "the old object no longer drives the view")

        second.count = 1
        #expect(color(of: graph) == .of(.red))
    }

    // MARK: EnvironmentObject

    @Test func `environment object is found by type`() {
        let model = Model()
        model.count = 1
        let graph = ViewGraph(rootView: Reader().environmentObject(model), size: size)

        #expect(color(of: graph) == .of(.red))
    }

    @Test func `environment object follows the object`() {
        let model = Model()
        let graph = ViewGraph(rootView: Reader().environmentObject(model), size: size)
        #expect(color(of: graph) == .of(.blue))

        model.count = 1

        #expect(color(of: graph) == .of(.red))
    }

    @Test func `inner environment object overrides the outer one`() {
        let outer = Model()
        let inner = Model()
        inner.count = 1

        let graph = ViewGraph(rootView: Reader().environmentObject(inner).environmentObject(outer), size: size)

        // Modifiers apply inside-out: `.environmentObject(inner)` is closest to the reader.
        #expect(color(of: graph) == .of(.red))
    }

    @Test func `scene environment object is written to the environment`() {
        let model = Model()
        let scene = Window("t", id: "w") { Text("x") }.environmentObject(model)
        let fixture = SceneFixture(scene)

        let environment = fixture.outputs.environmentValues.wrappedValue

        #expect(environment[object: Model.self] === model)
    }
}
