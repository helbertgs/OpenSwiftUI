//
// ViewGraphFixtures.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
import Testing
@testable import OpenSwiftUI

/// A primitive that is `size` big whatever the proposal, and fills its frame with `color`.
struct FixedBox : View {
    typealias Body = Never

    var size: Size3D
    var color: Color = .red

    init(_ width: Double, _ height: Double, color: Color = .red) {
        size = Size3D(width: width, height: height)
        self.color = color
    }

    static func _makeView(view: _GraphValue<FixedBox>, inputs: _ViewInputs) -> _ViewOutputs {
        .makePrimitive(
            name: "FixedBox",
            inputs: inputs,
            layoutComputer: { .fixed(view.wrappedValue.size) },
            draw: {
                let color = view.wrappedValue.color.resolve(in: inputs.environment.wrappedValue)
                return [.drawing(.color(color), in: inputs.bounds)]
            }
        )
    }
}

/// A leaf of a recorded list: its frame and what it draws, with the effects around it left out.
struct Leaf {
    var frame: Rect3D
    var value: DisplayList.Content.Value
}

extension DisplayList {

    /// Every content item, depth first, in drawing order.
    var leaves: [Leaf] {
        items.flatMap { item -> [Leaf] in
            switch item.value {
            case .empty: []
            case .content(let content): [Leaf(frame: item.frame, value: content.value)]
            case .effect(_, let list): list.leaves
            }
        }
    }

    /// The frames of the `.color` leaves, as `(x, y, width, height)`.
    var colorFrames: [[Double]] {
        leaves.compactMap { leaf in
            guard case .color = leaf.value else { return nil }
            return [leaf.frame.minX, leaf.frame.minY, leaf.frame.size.width, leaf.frame.size.height]
        }
    }
}

extension Color.Resolved {
    static func of(_ color: Color) -> Color.Resolved { color.resolve(in: EnvironmentValues()) }
}

/// The display list of `view` proposed `size`.
@MainActor
func displayList<V: View>(of view: V, size: Size3D, environment: EnvironmentValues = EnvironmentValues()) -> DisplayList {
    let graph = ViewGraph(rootView: view, environment: environment, size: size)
    graph.updateOutputs(at: 0)
    return graph.displayList().0
}

/// The size `view` reports for `proposal`, asked of its layout computer.
@MainActor
func measure<V: View>(_ view: V, _ proposal: ProposedViewSize, environment: EnvironmentValues = EnvironmentValues()) -> Size3D {
    let graph = Graph()
    let environmentAttribute = graph.input(environment)
    let base = _GraphInputs.makeRoot(graph: graph, environment: environmentAttribute)
    let inputs = _ViewInputs.makeRoot(base: base, size: .zero)
    let outputs = _GraphContext.withGraph(graph) {
        V._makeView(view: _GraphValue(attribute: graph.input(view)), inputs: inputs)
    }
    return _GraphContext.withGraph(graph) {
        outputs.layoutComputer!.wrappedValue.sizeThatFits(proposal)
    }
}

/// The frames of the `.color` leaves of `view`, proposed `size`.
@MainActor
func colorFrames<V: View>(of view: V, size: Size3D, environment: EnvironmentValues = EnvironmentValues()) -> [[Double]] {
    displayList(of: view, size: size, environment: environment).colorFrames
}
