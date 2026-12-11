//
// WindowToolbarStyleModifier.swift
// OpenSwiftUI
//
// Created by Mariana Rios on Jan 20, 2025.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Swift

public struct WindowToolbarStyleModifier<Style: WindowToolbarStyle>: SceneModifier {
    // MARK: - Type Alias.

    public typealias Body = Never

    // MARK: - Property(ies).

    nonisolated(unsafe) var style: Style

    // MARK: - Function(s).

    public func body(content _: Content) -> Never {
        fatalError()
    }

    // MARK: - Static Function(s).

    public static func _makeScene(
        modifier: _GraphValue<WindowToolbarStyleModifier<Style>>,
        inputs: _SceneInputs,
        body: (_Graph, _SceneInputs) -> _SceneOutputs,
    ) -> _SceneOutputs {
        body(
            _Graph(modifier.projectedValue.graph),
            inputs.writingEnvironment(
                of: modifier, name: "windowToolbarStyle",
                mark: { _ in \EnvironmentValues.windowToolbarStyle },
            ) { modifier, environment in
                environment.windowToolbarStyle = modifier.style
            },
        )
    }
}
