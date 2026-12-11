//
// EnvironmentTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@MainActor
private final class Counter {
    var evaluations = 0
}

/// Red when the display scale is above 1, blue otherwise.
private struct ScaleProbe: View {
    let counter: Counter
    @Environment(\.displayScale) private var scale

    var body: some View {
        let _ = counter.evaluations += 1
        scale > 1 ? Color.red : Color.blue
    }
}

@MainActor
struct EnvironmentTests {
    private let size = Size3D(width: 10, height: 10)

    private func color(of graph: ViewGraph) -> Color.Resolved? {
        graph.updateOutputs(at: 0)
        for leaf in graph.displayList().0.leaves {
            if case let .color(color) = leaf.value { return color }
        }
        return nil
    }

    @Test func `reads the default outside any graph`() {
        let environment = Environment(\.displayScale)
        #expect(environment.wrappedValue == 1)
    }

    @Test func `reads the nodes environment`() {
        var environment = EnvironmentValues()
        environment.displayScale = 2
        let graph = ViewGraph(rootView: ScaleProbe(counter: Counter()), environment: environment, size: size)

        #expect(color(of: graph) == .of(.red))
    }

    @Test func `follows changes of the environment`() {
        let graph = ViewGraph(rootView: ScaleProbe(counter: Counter()), size: size)
        #expect(color(of: graph) == .of(.blue))

        var environment = EnvironmentValues()
        environment.displayScale = 2
        graph.setEnvironment(environment)

        #expect(color(of: graph) == .of(.red))
    }

    @Test func `a modifier overrides the environment for its subtree`() {
        let counter = Counter()
        let graph = ViewGraph(rootView: ScaleProbe(counter: counter).environment(\.displayScale, 3), size: size)

        #expect(color(of: graph) == .of(.red))
    }

    @Test func `body is evaluated once per stable environment`() {
        let counter = Counter()
        let graph = ViewGraph(rootView: ScaleProbe(counter: counter), size: size)
        _ = color(of: graph)
        _ = color(of: graph)

        #expect(counter.evaluations == 1)
    }
}
