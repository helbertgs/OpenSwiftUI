//
// AppGraph.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 3, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A graph host for an app: the root of the runtime graph hierarchy.
///
/// It owns the attribute graph built from an ``App`` and the outputs of its scenes. Like ``ViewGraph``, it builds a
/// complete `GraphHost.Data` (root inputs, a global subgraph and a root subgraph), so it is a real host: it can be
/// invalidated from any thread, runs transactions, and receives values pushed by a parent through
/// ``GraphHost/setNeedsUpdate(mayDeferUpdate:values:)``.
///
/// The wiring mirrors how views are built:
///
/// - the app value is an *input* attribute;
/// - the app's `body` is a *rule* that reads the app attribute, so it is evaluated inside the graph (and can be
///   re-evaluated when the app changes);
/// - `_makeScene` runs inside ``_GraphContext/withGraph(_:_:)`` so property wrappers that rely on the implicit
///   context see the right graph.
///
/// The app graph outlives its scenes: it is kept alive for as long as the app runs.
class AppGraph: GraphHost {
    // MARK: - Checking characteristics.

    /// The inputs the root scene was built with.
    let inputs: _SceneInputs

    /// The outputs of the app's root scene.
    let outputs: _SceneOutputs

    private let environmentAttribute: Attribute<EnvironmentValues>
    private let scenePhaseAttribute: Attribute<ScenePhase>

    /// The scene phase of the app, as an attribute scenes can read.
    var scenePhaseValue: Attribute<ScenePhase> { scenePhaseAttribute }

    // MARK: - Creating an app graph.

    /// The environment the app's scenes inherit unless another is provided.
    static var defaultEnvironment: EnvironmentValues {
        var environment = EnvironmentValues()
        environment.platformSystem = .current
        return environment
    }

    /// Builds the app graph.
    ///
    /// - Parameters:
    ///   - app: The app whose `body` describes the scenes.
    ///   - environment: The environment inherited by the app's scenes.
    ///   - waker: Wakes the event loop when the graph is invalidated.
    init<A>(
        app: A, environment: EnvironmentValues = AppGraph.defaultEnvironment, waker: LoopWaker? = nil,
    ) where A: App {
        let graph = Graph()
        let environmentAttribute = graph.input(name: "environment", environment)
        let base = _GraphInputs.makeRoot(
            graph: graph, environment: environmentAttribute, transaction: Transaction(),
        )
        let sceneInputs = _SceneInputs(environment: environmentAttribute, phase: .inactive)

        let appAttribute = graph.input(name: "\(A.self)", app)
        let bodyAttribute = graph.rule(name: "\(A.self).body") {
            appAttribute.wrappedValue.body
        }
        let sceneOutputs = _GraphContext.withGraph(graph) {
            A.Body._makeScene(scene: _GraphValue(attribute: bodyAttribute), inputs: sceneInputs)
        }

        let globalSubgraph = Subgraph(graph: graph)
        let data = GraphHost.Data(
            environment: environment,
            globalSubgraph: globalSubgraph,
            graph: graph,
            hostPreferenceKeys: NoHostPreferenceKey(),
            inputs: base,
            isHiddenForReuse: false,
            isRemoved: false,
            phase: .inserted,
            rootSubgraph: Subgraph(graph: graph, parent: globalSubgraph),
            time: 0,
            transaction: Transaction(),
            transactionSeed: 0,
            updateSeed: 0,
        )
        inputs = sceneInputs
        outputs = sceneOutputs
        self.environmentAttribute = environmentAttribute
        scenePhaseAttribute = graph.input(name: "scenePhase", ScenePhase.inactive)
        super.init(updateGroup: .main, data: data, waker: waker)
    }

    /// Builds the app graph for `app`.
    convenience init(_ app: some App, environment: EnvironmentValues = AppGraph.defaultEnvironment) {
        self.init(app: app, environment: environment)
    }

    // MARK: - Receiving values from a parent.

    override func setEnvironment(_ environment: EnvironmentValues) {
        super.setEnvironment(environment)
        environmentAttribute.wrappedValue = environment
    }

    override func setScenePhase(_ phase: ScenePhase) {
        super.setScenePhase(phase)
        scenePhaseAttribute.wrappedValue = phase
    }
}
