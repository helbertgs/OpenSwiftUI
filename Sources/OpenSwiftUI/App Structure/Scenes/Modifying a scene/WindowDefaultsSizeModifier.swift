//
// WindowDefaultsSizeModifier.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 22, 2023.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import OpenSpatial

struct WindowDefaultsSizeModifier: @MainActor SceneModifier {
    // MARK: - Property(ies).

    let width: Double
    let height: Double

    // MARK: - Function(s).

    func body(content _: Content) -> Never {
        fatalError()
    }

    // MARK: - Static Function(s).

    static func _makeScene(
        modifier: _GraphValue<WindowDefaultsSizeModifier>,
        inputs: _SceneInputs,
        body: (_Graph, _SceneInputs) -> _SceneOutputs,
    ) -> _SceneOutputs {
        body(
            _Graph(modifier.projectedValue.graph),
            inputs.writingEnvironment(
                of: modifier, name: "windowDefaultSize", mark: { _ in \EnvironmentValues.windowDefaultSize },
            ) { modifier, environment in
                environment.windowDefaultSize = Size3D(width: modifier.width, height: modifier.height)
            },
        )
    }
}
