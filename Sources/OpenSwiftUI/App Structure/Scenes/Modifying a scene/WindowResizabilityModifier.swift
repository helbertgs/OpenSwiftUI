//
// WindowResizabilityModifier.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 22, 2023.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Swift

@frozen
public struct WindowResizabilityModifier: @MainActor SceneModifier {
    // MARK: - Property(ies).

    public let resizability: WindowResizability

    // MARK: - Constructor(s).

    @inlinable
    public init(resizability: WindowResizability) {
        self.resizability = resizability
    }

    // MARK: - Function(s).

    public func body(content _: Content) -> some Scene {
        fatalError()
    }

    public static func _makeScene(
        modifier: _GraphValue<WindowResizabilityModifier>,
        inputs: _SceneInputs,
        body: (_Graph, _SceneInputs) -> _SceneOutputs,
    ) -> _SceneOutputs {
        body(
            _Graph(modifier.projectedValue.graph),
            inputs.writingEnvironment(
                of: modifier, name: "windowResizability",
                mark: { _ in \EnvironmentValues.windowResizability },
            ) { modifier, environment in
                environment.windowResizability = modifier.resizability
            },
        )
    }
}
