//
// WindowToolbarLabelStyleModifier.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Jan 4, 2025.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

public struct WindowToolbarLabelStyleModifier: SceneModifier {
    // MARK: - Type Alias.

    public typealias Body = Never

    // MARK: - Property(ies).

    nonisolated(unsafe) var data: Data

    // MARK: - Function(s).

    public func body(content _: Content) -> Never {
        fatalError()
    }

    // MARK: - Static Function(s).

    public static func _makeScene(
        modifier: _GraphValue<WindowToolbarLabelStyleModifier>,
        inputs: _SceneInputs,
        body: (_Graph, _SceneInputs) -> _SceneOutputs,
    ) -> _SceneOutputs {
        body(
            _Graph(modifier.projectedValue.graph),
            inputs.writingEnvironment(
                of: modifier, name: "windowToolbarLabelStyle",
                mark: { _ in \EnvironmentValues.windowToolbarLabelStyle },
            ) { modifier, environment in
                switch modifier.data {
                case let .fixed(style): environment.windowToolbarLabelStyle = style
                case let .variable(binding): environment.windowToolbarLabelStyle = binding.wrappedValue
                }
            },
        )
    }
}

extension WindowToolbarLabelStyleModifier {
    /// A type that describes the label style to apply to a window's toolbar.
    enum Data {
        /// A fixed label style.
        case fixed(ToolbarLabelStyle)

        /// A variable label style, that can be updated at runtime.
        case variable(Binding<ToolbarLabelStyle>)
    }
}
