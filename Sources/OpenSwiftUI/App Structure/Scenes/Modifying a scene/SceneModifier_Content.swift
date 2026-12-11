//
// SceneModifier_Content.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Oct 11, 2023.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

@MainActor @preconcurrency
public struct SceneModifier_Content<Modifier: SceneModifier>: Scene {
    public var body: Never { fatalError() }

    // MARK: - Static Function(s).

    public static func _makeScene(
        scene _: _GraphValue<SceneModifier_Content<Modifier>>, inputs _: _SceneInputs,
    ) -> _SceneOutputs {
        fatalError()
    }
}
