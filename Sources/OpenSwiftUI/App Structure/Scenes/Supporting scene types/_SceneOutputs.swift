//
// _SceneOutputs.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Oct 11, 2023.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import OpenSpatial

/// The result of `_makeScene`, containing the scene's view graph and window metadata.
public struct _SceneOutputs {
    var id: Attribute<String>
    var title: Attribute<Text?>
    var position: Attribute<Point3D>
    var size: Attribute<Size3D>
    var environmentValues: Attribute<EnvironmentValues>
    var preferenceValues: Attribute<PreferenceValues>

    /// The windows the scene declares, as values. An empty list is a scene that opens nothing.
    var entries: Attribute<[SceneEntry]>
}

@MainActor
extension _SceneOutputs {
    /// Outputs for a scene that declares `entries`, with `id`, `title` and `size` taken from them.
    init(graph: Graph, inputs: _SceneInputs, name: String, entries: Attribute<[SceneEntry]>) {
        self.init(
            id: graph.rule(name: "\(name).id") { entries.wrappedValue.first?.id ?? "" },
            title: graph.rule(name: "\(name).title") { entries.wrappedValue.first?.title },
            position: graph.input(Point3D.zero),
            size: graph.rule(name: "\(name).size") { entries.wrappedValue.first?.defaultSize ?? .zero },
            environmentValues: inputs.environment,
            preferenceValues: graph.input(PreferenceValues()),
            entries: entries,
        )
    }
}
