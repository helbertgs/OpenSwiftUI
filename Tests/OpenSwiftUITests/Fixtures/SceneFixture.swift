//
// SceneFixture.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 3, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI

/// Builds a scene the way `AppSceneGraph` does, but keeps the scene attribute
/// reachable so tests can change the scene and observe the outputs follow.
///
/// Deliberately does *not* wrap `_makeScene` in `_GraphContext.withGraph`, so
/// tests prove the scene flow works without an ambient graph.
@MainActor
struct SceneFixture<S> where S : Scene {

    /// The graph that owns every attribute of the scene.
    let graph: Graph

    /// The attribute holding the scene value; writing it simulates a body update.
    let scene: Attribute<S>

    /// The inputs the scene was built with.
    let inputs: _SceneInputs

    /// The outputs produced by `_makeScene`.
    let outputs: _SceneOutputs

    init(_ scene: S, environment: EnvironmentValues = EnvironmentValues()) {
        let graph = Graph()
        let attribute = graph.input(scene)
        let inputs = _SceneInputs(graph: graph, environment: environment)

        self.graph = graph
        self.scene = attribute
        self.inputs = inputs
        self.outputs = S._makeScene(scene: _GraphValue(attribute: attribute), inputs: inputs)
    }

    /// Replaces the scene value and propagates the change through the graph.
    func update(_ newScene: S) {
        scene.wrappedValue = newScene
        graph.flushPendingChanges()
    }

    /// Changes one inherited environment key and propagates the change.
    func setInherited<K>(_ key: K.Type, to value: K.Value) where K : EnvironmentKey {
        inputs.environment.set(key, to: value)
        graph.flushPendingChanges()
    }
}
