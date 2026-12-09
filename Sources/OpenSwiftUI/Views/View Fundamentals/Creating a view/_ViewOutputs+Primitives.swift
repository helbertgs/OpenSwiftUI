//
// _ViewOutputs+Primitives.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

/// The size that a view with no opinion about its size takes when nothing is proposed.
let idealPrimitiveSize = Size3D(width: 10, height: 10, depth: 0)

extension _ViewInputs {

    /// The view's frame in root coordinates: where the parent put it and the size it gave it.
    /// Reading it inside a rule makes the rule depend on both attributes.
    var bounds: Rect3D {
        Rect3D(origin: position.wrappedValue, size: size.wrappedValue)
    }
}

@MainActor
extension _ViewOutputs {

    /// The outputs of a view that draws with one rule and measures with another.
    ///
    /// - Parameters:
    ///   - inputs: The inputs of the view.
    ///   - layoutComputer: A rule that gives the size for a proposal. It runs again when what it reads changes.
    ///   - draw: A rule that gives the items of the view. It reads `inputs.bounds` and the environment.
    static func makePrimitive(
        name: String,
        inputs: _ViewInputs,
        layoutComputer: @escaping () -> LayoutComputer,
        draw: @escaping () -> [DisplayList.Item]
    ) -> _ViewOutputs {
        let graph = inputs.graph
        return _ViewOutputs(
            layoutComputer: graph.rule(name: "\(name).layoutComputer", layoutComputer),
            preferences: PreferencesOutputs(),
            displayList: graph.rule(name: "\(name).displayList") { DisplayList(items: draw()) }
        )
    }
}

extension DisplayList.Item {

    /// An item that draws `value` in `frame`.
    static func drawing(_ value: DisplayList.Content.Value, in frame: Rect3D) -> DisplayList.Item {
        DisplayList.Item(frame: frame, value: .content(DisplayList.Content(value)))
    }
}
