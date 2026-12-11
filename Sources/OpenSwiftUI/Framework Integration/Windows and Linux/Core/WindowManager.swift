//
// WindowManager.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import OpenSpatial

/// Opens the windows the scenes declare, and keeps them as their scenes say.
///
/// The manager is the policy; the platform is the mechanism. It reads the ``SceneEntry`` values the app graph produced,
/// resolves a ``WindowConfiguration`` for each one, and applies it to the window system: it creates the window hidden,
/// positions and sizes it, installs its content, and shows it last, so no frame ever appears in the wrong place.
/// When a configuration changes it sends the window system only what differs.
///
/// Every window has its own OpenGL context: nothing is shared between windows. The app ends when the last window closes,
/// because the frame loop ends then.
@MainActor
final class WindowManager {
    /// One window that was opened for an entry.
    struct Instance {
        /// The `id` of the entry the window was opened for.
        let entryID: String
        /// The configuration last applied to the window.
        var configuration: WindowConfiguration
        let window: _Window
    }

    /// How far, in screen coordinates, each further window of the same entry is moved from the previous one.
    static let cascadeOffset = 30

    let platform: Windowing.GLFW.Platform
    let loop: WindowLoopCoordinator
    let requirements: RenderRequirements

    /// The windows that were opened and are not closed.
    var instances: [Instance] {
        all.filter(\.window.isOpen)
    }

    private var all: [Instance] = []

    /// The entries the scenes declare now: what `openWindow(id:)` can open.
    private(set) var entries: [SceneEntry] = []

    init(
        platform: Windowing.GLFW.Platform,
        loop: WindowLoopCoordinator,
        requirements: RenderRequirements = Rendering.OpenGL.Renderer.requirements,
    ) {
        self.platform = platform
        self.loop = loop
        self.requirements = requirements
        loop.onWakeUp = { [weak self] in
            self?.deliverInput()
            self?.commitStates()
            self?.wakeDeadlines()
        }
        loop.timeout = { [weak self] in self?.secondsUntilNextUpdate() }
    }

    // MARK: Committing state

    /// Hands the queued input of every window to its graph, in order, before the state is committed.
    func deliverInput() {
        for instance in all where instance.window.isOpen {
            let events = instance.window.takeInput()
            guard !events.isEmpty, let host = instance.window.contentView as? any ViewRendererHost else {
                continue
            }
            for event in events { host.viewGraph.send(event) }
        }
    }

    /// The shortest wait until a window's graph wants to run again (an animation), or `nil` when none does.
    func secondsUntilNextUpdate() -> Double? {
        all.filter(\.window.isOpen).compactMap {
            ($0.window.contentView as? any DeadlineHost)?.secondsUntilNextUpdate
        }.min()
    }

    /// Asks the windows whose deadline is due for a frame.
    func wakeDeadlines() {
        for instance in all where instance.window.isOpen {
            (instance.window.contentView as? any DeadlineHost)?.deadlineReached()
        }
    }

    /// How many times a window's environment was written by ``commitStates()``.
    private(set) var commitCount = 0

    /// The phase last given to the windows of each scene.
    private var appliedPhases: [String: ScenePhase] = [:]

    /// Writes what changed in the windows to their content: **one** environment write per window, once per wake-up.
    ///
    /// A window whose state changed gets the values the state maps to (``WindowState/write(to:)``). The `scenePhase` of a
    /// scene is aggregated over its windows, so it also reaches the windows of the scene that did not change.
    func commitStates() {
        let open = all.filter(\.window.isOpen)
        let dirty = Set(open.indices.filter { open[$0].window.isDirty })
        var states: [Int: WindowState] = [:]
        for index in open.indices { states[index] = open[index].window.state }
        let phases = Dictionary(grouping: open.indices, by: { open[$0].entryID }).mapValues { indices in
            WindowState.scenePhase(of: indices.compactMap { states[$0] })
        }
        for (index, instance) in open.enumerated() {
            let phase = phases[instance.entryID] ?? .background
            let phaseChanged = appliedPhases[instance.entryID] != phase
            guard dirty.contains(index) || phaseChanged else { continue }
            let state = instance.window.takeState()
            guard let host = instance.window.contentView as? any ViewRendererHost else { continue }
            var environment = host.viewGraph.data.environment
            state.write(to: &environment)
            environment.scenePhase = phase
            host.viewGraph.setNeedsUpdate(
                mayDeferUpdate: true,
                values: ViewGraphRootValues(environment: environment, scenePhase: phase),
            )
            commitCount += 1
        }
        for (id, phase) in phases { appliedPhases[id] = phase }
    }

    private var system: any WindowSystem { platform.system }

    // MARK: Launch

    /// Opens one window for every entry that does not suppress its launch.
    ///
    /// - Returns: The windows that were opened. A window that cannot be created is reported on standard error and skipped.
    @discardableResult
    func launch(_ entries: [SceneEntry]) -> [_Window] {
        self.entries = entries
        var windows: [_Window] = []
        for entry in entries where WindowConfiguration(entry).launch != .suppressed {
            if let window = open(entry) { windows.append(window) }
        }
        return windows
    }

    // MARK: Opening

    /// The monitor new windows open on: the one that holds most of the focused window, or the primary one.
    func defaultDisplay() -> DisplayInfo? {
        let displays = system.displays()
        if let focused = instances.first(where: { system.geometry(of: $0.window.handle).isFocused }) {
            let geometry = system.geometry(of: focused.window.handle)
            let best = displays.max { overlap(of: geometry, with: $0) < overlap(of: geometry, with: $1) }
            if let best, overlap(of: geometry, with: best) > 0 { return best }
        }
        return displays.first(where: \.isPrimary) ?? displays.first
    }

    private func overlap(of window: WindowGeometry, with display: DisplayInfo) -> Int {
        let width = min(window.x + window.width, display.x + display.width) - max(window.x, display.x)
        let height =
            min(window.y + window.height, display.y + display.height) - max(window.y, display.y)
        return max(width, 0) * max(height, 0)
    }

    /// What `defaultWindowPlacement` is given: the default monitor and the windows that are open.
    func placementContext(display: DisplayInfo) -> WindowPlacementContext {
        WindowPlacementContext(
            defaultDisplay: DisplayProxy(display),
            windows: instances.map {
                WindowProxy(
                    id: $0.entryID,
                    phase: system.geometry(of: $0.window.handle).isFocused ? .active : .inactive,
                )
            },
        )
    }

    /// Opens a window for `entry`: hidden, configured, then shown.
    ///
    /// - Returns: The window, or `nil` when it could not be created.
    @discardableResult
    func open(_ entry: SceneEntry) -> _Window? {
        let configuration = WindowConfiguration(entry)
        // The content gets the actions that open and close windows, bound to this manager and to this window.
        let current = CurrentWindow()
        var environment = entry.environment
        environment.openWindow = OpenWindowAction { [weak self] id in self?.open(id: id) }
        environment.dismissWindow = DismissWindowAction(
            action: { [weak self] id in self?.close(id: id) },
            dismissCurrent: { current.window?.close() },
        )
        let content = entry.makeRoot(environment)
        let display = defaultDisplay()
        // The scenes speak in points; the window system in screen coordinates (pixels on Windows and X11).
        let k = display?.screenCoordinatesPerPoint ?? 1
        let visibleArea = display.map {
            Size3D(width: Double($0.workAreaWidth) / k, height: Double($0.workAreaHeight) / k)
        }
        var size = configuration.initialSize(content: content.viewGraph, visibleArea: visibleArea)
        let sameEntry = all.filter { $0.entryID == entry.id && $0.window.isOpen }.count
        var origin = position(
            of: configuration.position, size: size * k, in: display, cascade: sameEntry,
        )
        // `defaultWindowPlacement` decides size and position: a zero part of the answer keeps the scene's default.
        if let makePlacement = entry.environment.defaultSceneWindowPlacement, let display {
            let placement = makePlacement(
                WindowLayoutRoot(viewGraph: content.viewGraph), placementContext(display: display),
            )
            if placement.size.width > 0, placement.size.height > 0 { size = placement.size }
            if placement.position != .zero {
                origin = (
                    Int((placement.position.x * k).rounded()), Int((placement.position.y * k).rounded()),
                )
            }
        }

        var request = WindowRequest(
            title: configuration.title,
            width: Int((size.width * k).rounded()),
            height: Int((size.height * k).rounded()),
            x: origin?.x,
            y: origin?.y,
            displayID: display?.id,
            isVisible: false,
            isDecorated: configuration.isDecorated,
            isResizable: configuration.isResizable,
            isFloating: configuration.isFloating,
        )
        request.apply(requirements)

        let window: _Window
        do {
            window = try _Window(request: request, platform: platform)
        } catch {
            FileHandle.standardError.write(
                Foundation.Data("OpenSwiftUI: the window could not be opened: \(error)\n".utf8),
            )
            return nil
        }
        applyLimits(configuration, to: window, scale: k)
        window.contentView = content
        window.makeKeyAndOrderFront(nil)
        loop.add(window)
        current.window = window
        all.append(Instance(entryID: entry.id, configuration: configuration, window: window))
        return window
    }

    /// Holds the window an action was made for, which does not exist yet when the content is made.
    private final class CurrentWindow {
        weak var window: _Window?
    }

    /// Opens the scene with this `id`, as `openWindow(id:)` does.
    ///
    /// A `WindowGroup` opens a new window every time. A `Window` has one instance: when it is open, it comes to the front.
    ///
    /// - Returns: The window, or `nil` when no scene has this `id` or the window could not be created.
    @discardableResult
    func open(id: String) -> _Window? {
        guard let entry = entries.first(where: { $0.id == id }) else { return nil }
        if entry.kind != .windowGroup,
           let existing = all.first(where: { $0.entryID == id && $0.window.isOpen })
        {
            existing.window.makeKeyAndOrderFront(nil)
            return existing.window
        }
        return open(entry)
    }

    /// Where the window of `size` goes in the usable area of `display`, or `nil` to let the window system decide.
    private func position(
        of rule: WindowConfiguration.PositionRule, size: Size3D, in display: DisplayInfo?, cascade: Int,
    ) -> (x: Int, y: Int)? {
        guard let display else { return nil }
        let area = (
            x: Double(display.workAreaX), y: Double(display.workAreaY),
            width: Double(display.workAreaWidth), height: Double(display.workAreaHeight),
        )
        let unit: (x: Double, y: Double) = switch rule {
        case .centered: (0.5, 0.5)
        case let .unit(point): (point.x, point.y)
        }
        let offset = Double(cascade * Self.cascadeOffset)
        let x = area.x + (area.width - size.width) * unit.x + offset
        let y = area.y + (area.height - size.height) * unit.y + offset
        return (Int(x.rounded()), Int(y.rounded()))
    }

    private func applyLimits(_ configuration: WindowConfiguration, to window: _Window, scale: Double) {
        guard configuration.minSize != nil || configuration.maxSize != nil else { return }
        system.setSizeLimits(
            min: configuration.minSize.map { Self.pair($0, scale) },
            max: configuration.maxSize.map { Self.pair($0, scale) }, of: window.handle,
        )
    }

    /// A size in points as the window system takes it, in screen coordinates.
    private static func pair(_ size: Size3D, _ scale: Double) -> (width: Int, height: Int) {
        (Int((size.width * scale).rounded()), Int((size.height * scale).rounded()))
    }

    // MARK: Reconciling

    /// Applies the new state of the entries to the windows that are open.
    ///
    /// A window whose entry changed gets only the part of its configuration that differs. A window whose entry is gone is
    /// closed. The fields that matter only at creation (size, position) are not applied again.
    func reconcile(_ entries: [SceneEntry]) {
        self.entries = entries
        for index in all.indices where all[index].window.isOpen {
            guard let entry = entries.first(where: { $0.id == all[index].entryID }) else {
                all[index].window.close()
                continue
            }
            let new = WindowConfiguration(entry)
            apply(from: all[index].configuration, to: new, window: all[index].window)
            all[index].configuration = new
        }
    }

    private func apply(from old: WindowConfiguration, to new: WindowConfiguration, window: _Window) {
        let handle = window.handle
        if new.title != old.title { window.title = new.title }
        if new.minSize != old.minSize || new.maxSize != old.maxSize {
            let k = system.geometry(of: handle).screenCoordinatesPerPoint
            system.setSizeLimits(
                min: new.minSize.map { Self.pair($0, k) }, max: new.maxSize.map { Self.pair($0, k) },
                of: handle,
            )
        }
        if new.isResizable != old.isResizable {
            system.setAttribute(.resizable, new.isResizable, of: handle)
        }
        if new.isDecorated != old.isDecorated {
            system.setAttribute(.decorated, new.isDecorated, of: handle)
        }
        if new.isFloating != old.isFloating {
            system.setAttribute(.floating, new.isFloating, of: handle)
        }
    }

    // MARK: Closing

    /// Closes the windows opened for the entry with this `id`.
    func close(id: String) {
        for instance in all where instance.entryID == id && instance.window.isOpen {
            instance.window.close()
        }
    }
}
