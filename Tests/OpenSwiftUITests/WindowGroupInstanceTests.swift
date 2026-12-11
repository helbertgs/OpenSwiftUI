//
// WindowGroupInstanceTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

/// Lets a test reach the state of one window from outside the graph, and counts how often its content was made.
@MainActor
private final class Registry {
    var handles: [Handle] = []
    var made = 0

    func newHandle() -> Handle {
        let handle = Handle()
        handles.append(handle)
        made += 1
        return handle
    }
}

@MainActor
private final class Handle {
    var binding: Binding<Bool>?
}

private struct Toggler: View {
    let handle: Handle
    @State private var flag = false

    var body: some View {
        let _ = { handle.binding = $flag }()
        flag ? Color.red : Color.blue
    }
}

/// Reads the `openWindow` and `dismissWindow` actions of its window.
@MainActor
private final class Actions {
    var open: OpenWindowAction?
    var dismiss: DismissWindowAction?
}

private struct ActionReader: View {
    let actions: Actions
    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismissWindow) private var dismissWindow

    var body: some View {
        let _ = { actions.open = openWindow; actions.dismiss = dismissWindow }()
        Color.green
    }
}

private struct GroupScene: Scene {
    let registry: Registry
    var body: some Scene {
        WindowGroup("Group", id: "group") { Toggler(handle: registry.newHandle()) }
    }
}

private struct ReaderScene: Scene {
    let actions: Actions
    var body: some Scene {
        WindowGroup("Group", id: "group") { ActionReader(actions: actions) }
        Window("Single", id: "single") { Color.red.frame(width: 40, height: 40) }
            .defaultLaunchBehavior(.suppressed)
    }
}

@MainActor
@Suite("WindowGroupInstance")
struct WindowGroupInstanceTests {
    private func groupApp(_ registry: Registry) -> GroupScene {
        GroupScene(registry: registry)
    }

    private func entries<S: Scene>(_ scene: S) -> (SceneFixture<S>, [SceneEntry]) {
        let fixture = SceneFixture(scene)
        return (fixture, fixture.outputs.entries.wrappedValue)
    }

    private func color(of host: any ViewRendererHost) -> Color.Resolved? {
        host.viewGraph.setProposedSize(Size3D(width: 10, height: 10))
        host.viewGraph.updateOutputs(at: 0)
        for leaf in host.viewGraph.displayList().0.leaves {
            if case let .color(color) = leaf.value { return color }
        }
        return nil
    }

    // MARK: Instances

    @Test func `the content is made once per window not once per scene`() {
        let registry = Registry()
        let (fixture, list) = entries(groupApp(registry))

        let first = list[0].makeRoot(list[0].environment)
        let second = list[0].makeRoot(list[0].environment)

        #expect(registry.made == 2)
        #expect(first.viewGraph !== second.viewGraph)
        withExtendedLifetime(fixture) {}
    }

    @Test func `each window has its own state`() {
        let registry = Registry()
        let (fixture, list) = entries(groupApp(registry))
        let first = list[0].makeRoot(list[0].environment)
        let second = list[0].makeRoot(list[0].environment)
        _ = color(of: first); _ = color(of: second)

        registry.handles[0].binding?.wrappedValue = true

        #expect(color(of: first) == .of(.red))
        #expect(color(of: second) == .of(.blue))
        withExtendedLifetime(fixture) {}
    }

    @Test func `a window does not make its content again when the scene updates`() {
        let registry = Registry()
        let (fixture, list) = entries(groupApp(registry))
        _ = list[0].makeRoot(list[0].environment)

        fixture.update(groupApp(registry))

        #expect(registry.made == 1)
    }

    // MARK: openWindow and dismissWindow

    private func rig(_ actions: Actions) -> (WindowManagerRig, SceneFixture<ReaderScene>) {
        let rig = WindowManagerRig()
        let fixture = SceneFixture(ReaderScene(actions: actions))
        rig.manager.launch(fixture.outputs.entries.wrappedValue)
        evaluate(rig)
        return (rig, fixture)
    }

    /// Evaluates the content of every window, as the first frame does, so the views read their environment.
    private func evaluate(_ rig: WindowManagerRig) {
        for instance in rig.manager.instances {
            (instance.window.contentView as? any ViewRendererHost)?.viewGraph.updateOutputs(at: 0)
        }
    }

    @Test func `open window by ID opens A new window of A group every time`() throws {
        let actions = Actions()
        let (rig, fixture) = rig(actions)
        let open = try #require(actions.open)

        open(id: "group")
        open(id: "group")

        #expect(rig.manager.instances.filter { $0.entryID == "group" }.count == 3)
        #expect(rig.system.createRequests().count == 3)
        withExtendedLifetime(fixture) {}
    }

    @Test func `open window by ID opens A single window once and brings it to the front`() throws {
        let actions = Actions()
        let (rig, fixture) = rig(actions)
        let open = try #require(actions.open)

        open(id: "single")
        open(id: "single")

        #expect(rig.manager.instances.filter { $0.entryID == "single" }.count == 1)
        withExtendedLifetime(fixture) {}
    }

    @Test func `open window with an unknown ID does nothing`() throws {
        let actions = Actions()
        let (rig, fixture) = rig(actions)
        let before = rig.system.createRequests().count

        let open = try #require(actions.open)
        open(id: "nobody")

        #expect(rig.system.createRequests().count == before)
        withExtendedLifetime(fixture) {}
    }

    @Test func `dismiss window by ID closes every window of the scene`() throws {
        let actions = Actions()
        let (rig, fixture) = rig(actions)
        let open = try #require(actions.open)
        open(id: "group")

        let dismiss = try #require(actions.dismiss)
        dismiss(id: "group")
        for instance in rig.manager.instances { instance.window.update() }

        #expect(rig.manager.instances.isEmpty)
        withExtendedLifetime(fixture) {}
    }

    @Test func `dismiss window without an ID closes only the window it was read in`() throws {
        let actions = Actions()
        let (rig, fixture) = rig(actions)
        // The actions that the last window to be built stored are the ones of the newest window.
        let open = try #require(actions.open)
        open(id: "group")
        evaluate(rig)
        let dismiss = try #require(actions.dismiss)
        let newest = try #require(rig.manager.instances.last)

        dismiss()
        for instance in rig.manager.instances { instance.window.update() }

        #expect(rig.manager.instances.count == 1)
        #expect(rig.manager.instances.first?.window !== newest.window)
        withExtendedLifetime(fixture) {}
    }

    @Test func `the default actions are not traps`() {
        let environment = EnvironmentValues()

        environment.openWindow(id: "x")
        environment.openWindow(value: 1)
        environment.dismissWindow()
        environment.dismissWindow(id: "x")
        environment.dismissWindow(value: 1)
    }
}
