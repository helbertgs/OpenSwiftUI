//
// SceneWindowKeyModifier.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

/// Writes one window key of the scene: `windowLevel`, `defaultWindowPlacement`, `defaultLaunchBehavior` and the others whose
/// value is the key as it is. The outermost modifier of a key wins.
@MainActor
struct SceneWindowKeyModifier<Value> {
    let keyPath: WritableKeyPath<EnvironmentValues, Value>
    nonisolated(unsafe) let value: Value
}

extension SceneWindowKeyModifier: @MainActor SceneModifier {
    typealias Body = Never

    func body(content _: Content) -> Never {
        fatalError()
    }

    static func _makeScene(
        modifier: _GraphValue<SceneWindowKeyModifier<Value>>,
        inputs: _SceneInputs,
        body: (_Graph, _SceneInputs) -> _SceneOutputs,
    ) -> _SceneOutputs {
        body(
            _Graph(modifier.projectedValue.graph),
            inputs.writingEnvironment(of: modifier, name: "windowKey", mark: { $0.keyPath }) {
                modifier, environment in
                environment[keyPath: modifier.keyPath] = modifier.value
            },
        )
    }
}
