//
// WindowStyleModifier.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Jun 11, 2022.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Swift

public struct WindowStyleModifier<Style: WindowStyle>: Sendable, SceneModifier {
    // MARK: - Type Alias.

    public typealias Body = Never

    // MARK: - Property(ies).

    package nonisolated(unsafe) let style: Style

    // MARK: - Constructor(s).

    package init(style: Style) {
        self.style = style
    }

    // MARK: - Function(s).

    public func body(content _: Content) -> Never {
        fatalError()
    }

    // MARK: - Static Function(s).

    public static func _makeScene(
        modifier: _GraphValue<WindowStyleModifier<Style>>,
        inputs: _SceneInputs,
        body: (_Graph, _SceneInputs) -> _SceneOutputs,
    ) -> _SceneOutputs {
        body(
            _Graph(modifier.projectedValue.graph),
            inputs.writingEnvironment(
                of: modifier, name: "windowStyle", mark: { _ in \EnvironmentValues.windowStyle },
            ) { modifier, environment in
                environment.windowStyle = modifier.style
            },
        )
    }
}
