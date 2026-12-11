//
// AppGraphTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI
import Testing

private struct TinyApp: App {
    var body: some Scene {
        Window("Main", id: "main") {
            Text("Hello")
        }
    }
}

private enum MarkerKey: TransactionKey {
    static let defaultValue = false
}

@MainActor
@Suite("AppGraph")
struct AppGraphTests {
    @Test func `is A graph host with its own graph`() {
        let appGraph = AppGraph(app: TinyApp())
        let host: GraphHost = appGraph

        #expect(host.graph === appGraph.graph)
        #expect(host.isInstantiated == false)
    }

    @Test func `root subgraph is A child of the global subgraph`() {
        let appGraph = AppGraph(app: TinyApp())

        #expect(appGraph.rootSubgraph.parent === appGraph.globalSubgraph)
        #expect(appGraph.globalSubgraph.children.contains { $0 === appGraph.rootSubgraph })
    }

    @Test func `graph inputs read the environment of the app`() {
        var environment = AppGraph.defaultEnvironment
        environment.isEnabled = false
        let appGraph = AppGraph(app: TinyApp(), environment: environment)

        #expect(appGraph.graphInputs.isEnabled.wrappedValue == false)
        #expect(appGraph.inputs.environment.wrappedValue.isEnabled == false)
    }

    @Test func `builds the scene outputs from the app body`() {
        let appGraph = AppGraph(app: TinyApp())

        #expect(appGraph.outputs.id.wrappedValue == "main")
    }

    @Test func `root values push environment time transaction and scene phase`() {
        let appGraph = AppGraph(app: TinyApp())
        var environment = AppGraph.defaultEnvironment
        environment.isEnabled = false
        var transaction = Transaction()
        transaction[MarkerKey.self] = true

        appGraph.setNeedsUpdate(
            mayDeferUpdate: true,
            values: ViewGraphRootValues(environment: environment, transaction: transaction, time: 2.5, scenePhase: .active),
        )

        #expect(appGraph.graphInputs.isEnabled.wrappedValue == false)
        #expect(appGraph.data.transaction[MarkerKey.self])
        #expect(appGraph.data.time == 2.5)
        #expect(appGraph.scenePhase == .active)
        #expect(appGraph.scenePhaseValue.wrappedValue == .active)
        #expect(appGraph.mayDeferUpdate)
        #expect(appGraph.needsTransaction)
    }

    @Test func `values left out of the root values are unchanged`() {
        let appGraph = AppGraph(app: TinyApp())
        appGraph.setNeedsUpdate(mayDeferUpdate: false, values: ViewGraphRootValues(time: 1, scenePhase: .background))

        appGraph.setNeedsUpdate(mayDeferUpdate: false, values: ViewGraphRootValues(time: 2))

        #expect(appGraph.data.time == 2)
        #expect(appGraph.scenePhase == .background)
    }

    @Test func `pushing values wakes the loop`() {
        let waker = LoopWaker(postEmptyEvent: {})
        let appGraph = AppGraph(app: TinyApp(), waker: waker)

        appGraph.setNeedsUpdate(mayDeferUpdate: false, values: ViewGraphRootValues(scenePhase: .active))

        #expect(appGraph.consumeInvalidation())
    }

    @Test func `the old name still works until the rename`() {
        let appGraph = AppGraph(TinyApp())

        #expect(appGraph.outputs.id.wrappedValue == "main")
    }
}
