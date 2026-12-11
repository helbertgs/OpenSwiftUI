//
// CommandsModifier.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Jun 11, 2022.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Swift

public struct CommandsModifier<Value: Commands>: @MainActor SceneModifier {
    // MARK: - Type Alias.

    public typealias Body = Never

    // MARK: - Property(ies).

    var value: Value

    // MARK: - Function(s).

    public func body(content _: Content) -> Never {
        fatalError()
    }

    // MARK: - Static Function(s).

    public static func _makeScene(
        modifier: _GraphValue<CommandsModifier<Value>>,
        inputs: _SceneInputs,
        body: (_Graph, _SceneInputs) -> _SceneOutputs,
    ) -> _SceneOutputs {
        // Declared but not applied yet: the scene passes through unchanged.
        body(_Graph(modifier.projectedValue.graph), inputs)
    }
}
