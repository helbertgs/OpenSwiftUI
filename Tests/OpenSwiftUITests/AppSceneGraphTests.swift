//
// AppSceneGraphTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 3, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Testing
import OpenSpatial
@testable import OpenSwiftUI

private struct SingleWindowApp : App {
    var body: some Scene {
        Window("Main", id: "main") {
            Text("Hello")
        }
        .defaultSize(Size3D(width: 900, height: 450))
    }
}

/// Counts how many times its `body` is evaluated.
@MainActor
private final class BodyCounter {
    private(set) var count = 0
    func increment() { count += 1 }
}

private struct CountingApp : App {
    let counter = BodyCounter()

    var body: some Scene {
        let _ = counter.increment()
        Window("Main", id: "main") {
            Text("Hello")
        }
    }
}

/// A user-defined scene whose `body` is another scene, so it goes through the
/// default `Scene._makeScene`.
private struct CompositeScene : Scene {
    var body: some Scene {
        Window("Composite", id: "composite") {
            Text("Hello")
        }
    }
}

@MainActor
struct AppSceneGraphTests {

    @Test func buildsTheOutputsFromTheAppBody() {
        let sceneGraph = AppSceneGraph(SingleWindowApp())
        let outputs = sceneGraph.outputs

        #expect(outputs.id.wrappedValue == "main")
        #expect(outputs.title.wrappedValue?._resolveTitle() == "Main")
        #expect(outputs.size.wrappedValue == Size3D(width: 900, height: 450))
    }

    @Test func usesThePlatformEnvironmentByDefault() {
        let sceneGraph = AppSceneGraph(SingleWindowApp())

        #expect(sceneGraph.outputs.environmentValues.wrappedValue.platformSystem == .current)
    }

    @Test func usesTheGivenEnvironment() {
        var environment = EnvironmentValues()
        environment.platformSystem = .linux
        let sceneGraph = AppSceneGraph(SingleWindowApp(), environment: environment)

        #expect(sceneGraph.outputs.environmentValues.wrappedValue.platformSystem == .linux)
    }

    @Test func startsInactive() {
        let sceneGraph = AppSceneGraph(SingleWindowApp())

        #expect(sceneGraph.inputs.phase == .inactive)
    }

    @Test func evaluatesTheBodyInsideTheGraphOnlyOnce() {
        let app = CountingApp()
        let outputs = AppSceneGraph(app).outputs

        _ = outputs.id.wrappedValue
        _ = outputs.title.wrappedValue
        _ = outputs.size.wrappedValue

        #expect(app.counter.count == 1, "The body is a cached rule, not re-evaluated on every read")
    }

    @Test func buildsACompositeSceneWithoutAnAmbientGraphContext() {
        // `Scene._makeScene` must take the graph from the scene attribute and
        // not from `_GraphContext.current`, which is unset here.
        #expect(_GraphContext.current == nil)

        let fixture = SceneFixture(CompositeScene())

        #expect(fixture.outputs.id.wrappedValue == "composite")
        #expect(fixture.outputs.title.wrappedValue?._resolveTitle() == "Composite")
    }

    @Test func mainBuildsTheSceneGraphWithoutTrapping() {
        // Entry-point smoke test: `main()` builds the scene graph and hands it to
        // the application. A `fatalError` anywhere in that flow ends the test run.
        SingleWindowApp.main()
    }

    @Test func applicationKeepsTheSceneGraphAlive() throws {
        let application = Application()
        let sceneGraph = AppSceneGraph(SingleWindowApp())

        application.run(sceneGraph)

        let kept = try #require(application.sceneGraph)
        #expect(kept === sceneGraph)
    }
}
