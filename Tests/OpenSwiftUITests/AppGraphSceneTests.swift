//
// AppGraphSceneTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 3, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

private struct SingleWindowApp: App {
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

private struct CountingApp: App {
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
private struct CompositeScene: Scene {
    var body: some Scene {
        Window("Composite", id: "composite") {
            Text("Hello")
        }
    }
}

@MainActor
struct AppGraphSceneTests {
    @Test func `builds the outputs from the app body`() {
        let sceneGraph = AppGraph(SingleWindowApp())
        let outputs = sceneGraph.outputs

        #expect(outputs.id.wrappedValue == "main")
        #expect(outputs.title.wrappedValue?._resolveTitle() == "Main")
        #expect(outputs.size.wrappedValue == Size3D(width: 900, height: 450))
    }

    @Test func `uses the platform environment by default`() {
        let sceneGraph = AppGraph(SingleWindowApp())

        #expect(sceneGraph.outputs.environmentValues.wrappedValue.platformSystem == .current)
    }

    @Test func `uses the given environment`() {
        var environment = EnvironmentValues()
        environment.platformSystem = .linux
        let sceneGraph = AppGraph(SingleWindowApp(), environment: environment)

        #expect(sceneGraph.outputs.environmentValues.wrappedValue.platformSystem == .linux)
    }

    @Test func `starts inactive`() {
        let sceneGraph = AppGraph(SingleWindowApp())

        #expect(sceneGraph.inputs.phase == .inactive)
    }

    @Test func `evaluates the body inside the graph only once`() {
        let app = CountingApp()
        let sceneGraph = AppGraph(app)
        let outputs = sceneGraph.outputs

        _ = outputs.id.wrappedValue
        _ = outputs.title.wrappedValue
        _ = outputs.size.wrappedValue

        #expect(app.counter.count == 1, "The body is a cached rule, not re-evaluated on every read")
        withExtendedLifetime(sceneGraph) {}
    }

    @Test func `builds A composite scene without an ambient graph context`() {
        // `Scene._makeScene` must take the graph from the scene attribute and
        // not from `_GraphContext.current`, which is unset here.
        #expect(_GraphContext.current == nil)

        let fixture = SceneFixture(CompositeScene())

        #expect(fixture.outputs.id.wrappedValue == "composite")
        #expect(fixture.outputs.title.wrappedValue?._resolveTitle() == "Composite")
    }

    @Test func `application opens the windows and keeps the scene graph alive`() throws {
        let rig = WindowManagerRig()
        let application = Application(platform: rig.platform, windowLoop: rig.loop)
        rig.system.onWaitEvents = { [system = rig.system] _ in
            for instance in application.windowManager.instances { system.setShouldClose(true, of: instance.window.handle) }
        }
        let sceneGraph = AppGraph(SingleWindowApp())

        application.run(sceneGraph)

        let kept = try #require(application.sceneGraph)
        #expect(kept === sceneGraph)
        #expect(rig.system.createRequests().count == 1)
    }

    // MARK: - Hosts and windows

    @Test func `building the sample scene creates one host with A text root`() throws {
        let sceneGraph = AppGraph(SingleWindowApp())
        let host = try #require(sceneGraph.firstHost())

        #expect(host.viewGraph.rootView is Attribute<Text>)
        #expect(host.viewGraph.rendererHost === host)
    }

    @Test func `opening the windows shows the host in A window of the default size`() throws {
        let sceneGraph = AppGraph(SingleWindowApp())
        let rig = WindowManagerRig()

        let windows = rig.manager.launch(sceneGraph.outputs.entries.wrappedValue)

        #expect(windows.count == 1)
        let window = try #require(windows.first)
        #expect(rig.system.titles[window.handle] == "Main")
        let geometry = rig.system.geometry(of: window.handle)
        #expect(geometry.width == 900 && geometry.height == 450)
        #expect((window.contentView as? any ViewRendererHost)?.viewGraph.rootView is Attribute<Text>)
        #expect(rig.loop.windows.count == 1)
    }

    @Test func `a window without A default size opens at the size of its content`() throws {
        struct PlainApp: App {
            var body: some Scene {
                Window("Plain", id: "plain") { Color.red.frame(width: 120, height: 80) }
            }
        }
        let rig = WindowManagerRig()
        let sceneGraph = AppGraph(PlainApp())
        let window = try #require(rig.manager.launch(sceneGraph.outputs.entries.wrappedValue).first)

        let geometry = rig.system.geometry(of: window.handle)
        #expect(geometry.width == 120 && geometry.height == 80)
    }

    @Test func `a window group creates A host too`() throws {
        struct GroupApp: App {
            var body: some Scene {
                WindowGroup("Group") { Text("Hello") }
            }
        }
        let sceneGraph = AppGraph(GroupApp())
        let rig = WindowManagerRig()
        let window = try #require(rig.manager.launch(sceneGraph.outputs.entries.wrappedValue).first)

        #expect(sceneGraph.firstHost()?.viewGraph.rootView is Attribute<Text>)
        #expect(rig.system.titles[window.handle] == "Group")
    }

    @Test func `a window that cannot be created is skipped`() {
        let rig = WindowManagerRig()
        rig.system.createSucceeds = false

        let sceneGraph = AppGraph(SingleWindowApp())
        let windows = rig.manager.launch(sceneGraph.outputs.entries.wrappedValue)

        #expect(windows.isEmpty)
        #expect(rig.loop.windows.isEmpty)
    }

    @Test func `the host draws the content of the window`() throws {
        struct BoxApp: App {
            var body: some Scene {
                Window("Box", id: "box") { Color.red.frame(width: 10, height: 10) }
                    .defaultSize(Size3D(width: 30, height: 30))
            }
        }
        let sceneGraph = AppGraph(BoxApp())
        let host = try #require(sceneGraph.firstHost())
        host.viewGraph.setProposedSize(Size3D(width: 30, height: 30))
        host.viewGraph.updateOutputs(at: 0)

        #expect(host.viewGraph.displayList().0.colorFrames == [[10, 10, 10, 10]])
    }
}
