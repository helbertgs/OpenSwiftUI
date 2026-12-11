//
// EnvironmentKeyWritingModifier.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Apr 21, 2022.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Swift

@MainActor
@frozen public struct _EnvironmentKeyWritingModifier<Value> {
    // MARK: - Type Alias.

    /// The type of view representing the body of this view.
    ///
    /// When you create a custom view, Swift infers this type from your
    /// implementation of the required ``View/body-swift.property`` property.
    public typealias Body = Never

    // MARK: - Property(ies).

    var keyPath: WritableKeyPath<EnvironmentValues, Value>

    /// The value.
    var value: Value

    // MARK: - Constructor(s).

    public init(keyPath: WritableKeyPath<EnvironmentValues, Value>, value: Value) {
        self.keyPath = keyPath
        self.value = value
    }
}

extension _EnvironmentKeyWritingModifier: ViewModifier {
    /// The content is built with an environment that has `value` written at `keyPath`; the layout is untouched.
    public static func _makeView(
        modifier: _GraphValue<_EnvironmentKeyWritingModifier<Value>>, inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs,
    ) -> _ViewOutputs {
        let graph = inputs.graph
        let inherited = inputs.environment
        let modifier = modifier.attribute(in: graph)

        // Same derivation as the scene version: the rule forwards the whole inherited environment, so it must not
        // use per-key tracking.
        var inputs = inputs
        inputs.environment = graph.rule(name: "environment") {
            _GraphContext.withoutKeyTracking {
                let writing = modifier.wrappedValue
                var environment = inherited.wrappedValue
                environment[keyPath: writing.keyPath] = writing.value
                return environment
            }
        }
        return body(_Graph(graph), inputs)
    }
}

extension _EnvironmentKeyWritingModifier: @MainActor SceneModifier {
    @MainActor public static func _makeScene(
        modifier: _GraphValue<_EnvironmentKeyWritingModifier<Value>>,
        inputs: _SceneInputs,
        body: (_Graph, _SceneInputs) -> _SceneOutputs,
    ) -> _SceneOutputs {
        let graph = modifier.projectedValue.graph
        let inherited = inputs.environment

        // Derive a new environment from the inherited one. Reading both the
        // inherited environment and the modifier inside the rule makes the
        // result depend on them, so upstream changes keep flowing down.
        //
        // The rule forwards the whole inherited environment, so it depends on
        // every key and must not use per-key tracking: writing through the key
        // path reads the written key first, and tracking only that key would
        // make the rule ignore changes to all the others.
        var inputs = inputs
        inputs.environment = graph.rule(name: "environment") {
            _GraphContext.withoutKeyTracking {
                let writing = modifier.wrappedValue
                var environment = inherited.wrappedValue
                environment[keyPath: writing.keyPath] = writing.value
                return environment
            }
        }

        return body(_Graph(graph), inputs)
    }
}
