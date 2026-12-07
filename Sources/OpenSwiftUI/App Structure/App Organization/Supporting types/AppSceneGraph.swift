//
// AppSceneGraph.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 3, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// Owns the attribute graph built from an ``App`` and the outputs of its scenes.
///
/// This is the app-level owner used by `run(_:)`: it creates the `Graph`, wires
/// the app into it and runs the app's root scene through `_makeScene`, then keeps
/// the graph and the resulting outputs alive for as long as the app runs.
///
/// The wiring mirrors how views are built:
///
/// - the app value is an *input* attribute;
/// - the app's `body` is a *rule* that reads the app attribute, so it is
///   evaluated inside the graph (and can be re-evaluated when the app changes);
/// - `_makeScene` runs inside ``_GraphContext/withGraph(_:_:)`` so property
///   wrappers that rely on the implicit context see the right graph.
///
/// It is intentionally lightweight and does not subclass `GraphHost`: building a
/// `GraphHost` requires a full `_GraphInputs`, a `Subgraph` and host preference
/// keys, none of which are needed to build the scene attributes yet.
@MainActor
final class AppSceneGraph {

    // MARK: - Checking characteristics.

    /// The attribute graph that owns every attribute created for the app.
    let graph: Graph

    /// The inputs the root scene was built with.
    let inputs: _SceneInputs

    /// The outputs of the app's root scene.
    let outputs: _SceneOutputs

    // MARK: - Creating a scene graph.

    /// The environment the app's scenes inherit unless another is provided.
    static var defaultEnvironment: EnvironmentValues {
        var environment = EnvironmentValues()
        environment.platformSystem = .current
        return environment
    }

    /// Builds the scene graph for an app.
    ///
    /// - Parameters:
    ///   - app: The app whose `body` describes the scenes.
    ///   - environment: The environment inherited by the app's scenes.
    init<A>(_ app: A, environment: EnvironmentValues = AppSceneGraph.defaultEnvironment) where A : App {
        let graph = Graph()
        let inputs = _SceneInputs(graph: graph, environment: environment, phase: .inactive)

        let appAttribute = graph.input(name: "\(A.self)", app)
        let bodyAttribute = graph.rule(name: "\(A.self).body") {
            appAttribute.wrappedValue.body
        }

        self.graph = graph
        self.inputs = inputs
        self.outputs = _GraphContext.withGraph(graph) {
            A.Body._makeScene(scene: _GraphValue(attribute: bodyAttribute), inputs: inputs)
        }
    }
}
