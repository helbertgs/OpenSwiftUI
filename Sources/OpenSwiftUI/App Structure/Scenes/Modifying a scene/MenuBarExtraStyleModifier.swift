//
// MenuBarExtraStyleModifier.swift
// OpenSwiftUI
//
// Created by Mariana Rios on Jan 20, 2025.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

@frozen
public struct MenuBarExtraStyleModifier<Style: MenuBarExtraStyle>: SceneModifier, Sendable {
    // MARK: - Property(ies).

    public nonisolated(unsafe) let style: Style

    // MARK: - Constructor(s).

    @inlinable
    public init(style: Style) {
        self.style = style
    }

    // MARK: - Function(s).

    public func body(content _: Content) -> some Scene {
        fatalError()
    }

    public static func _makeScene(
        modifier: _GraphValue<MenuBarExtraStyleModifier<Style>>,
        inputs: _SceneInputs,
        body: (_Graph, _SceneInputs) -> _SceneOutputs,
    ) -> _SceneOutputs {
        // Declared but not applied yet: the scene passes through unchanged.
        body(_Graph(modifier.projectedValue.graph), inputs)
    }
}
