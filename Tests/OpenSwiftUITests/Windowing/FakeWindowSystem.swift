//
// FakeWindowSystem.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI
import Synchronization

/// A `WindowSystem` for tests: it records every call, keeps the state of its windows, and fires events by hand.
@MainActor
final class FakeWindowSystem: WindowSystem {
    /// One recorded call.
    enum Call: Equatable {
        case initialize
        case terminate
        case createWindow(WindowRequest)
        case destroyWindow(WindowHandle)
        case setTitle(String, WindowHandle)
        case setPosition(Int, Int, WindowHandle)
        case setSize(Int, Int, WindowHandle)
        case setSizeLimits(min: [Int]?, max: [Int]?, WindowHandle)
        case setAttribute(WindowAttribute, Bool, WindowHandle)
        case setCursor(CursorStyle, WindowHandle)
        case waitEvents(Double?)
        case setEventSink(WindowHandle, installed: Bool)
    }

    private(set) var calls: [Call] = []
    private(set) var windows: [WindowHandle: WindowGeometry] = [:]
    private(set) var titles: [WindowHandle: String] = [:]
    private(set) var cursors: [WindowHandle: CursorStyle] = [:]
    private var sinks: [WindowHandle: any WindowEventSink] = [:]
    private var nextID = 1

    /// The monitors the fake reports.
    var monitors: [DisplayInfo] = [DisplayInfo(id: 1, name: "Primary", width: 1920, height: 1080, isPrimary: true)]

    /// The scale every new window starts with.
    var initialContentScale = 1.0

    /// The screen coordinates per point every new window starts with: the scale on Windows and X11, 1 on macOS.
    var initialScreenCoordinatesPerPoint = 1.0

    /// Whether `initialize()` succeeds.
    var initializeSucceeds = true

    /// Whether `createWindow` succeeds.
    var createSucceeds = true

    /// Decides per request whether the window is created, to script a failure of the multisampled attempt.
    var createsWindow: (WindowRequest) -> Bool = { _ in true }

    var lastErrorMessage: String?

    /// Called by `waitEvents`, so a test can fire events as if they arrived while the loop slept.
    var onWaitEvents: ((Double?) -> Void)?

    /// The window whose context is current.
    private(set) var current: WindowHandle?

    /// Whether `makeContextCurrent` takes effect.
    var switchesSucceed = true

    /// Whether `loadGraphics()` succeeds.
    var loaderSucceeds = true

    private(set) var makeCurrentCalls = 0
    private(set) var destroyed: [WindowHandle] = []

    /// Closing flags, set by `setShouldClose`.
    private var closing: Set<WindowHandle> = []

    private(set) var swapCount = 0

    /// A readable log of context and teardown calls, shared with ``RecordingWindowResources`` so the relative order can be checked.
    var log: [String] = []

    /// Pretends a window exists and has this context current, without a `createWindow` call.
    func adopt(_ window: WindowHandle, current: Bool = false) {
        windows[window] = windows[window] ?? WindowGeometry()
        if current { self.current = window }
    }

    private let posts = Mutex<Int>(0)

    /// How many times `postEmptyEvent()` was called, from any thread.
    var postedEmptyEvents: Int { posts.withLock { $0 } }

    // MARK: WindowSystem

    func initialize() -> Bool {
        calls.append(.initialize)
        if !initializeSucceeds { lastErrorMessage = "initialize failed" }
        return initializeSucceeds
    }

    func terminate() {
        calls.append(.terminate)
    }

    func createWindow(_ request: WindowRequest) -> WindowHandle? {
        calls.append(.createWindow(request))
        guard createSucceeds, createsWindow(request) else {
            lastErrorMessage = "create failed"
            return nil
        }
        let handle = WindowHandle(id: nextID)
        nextID += 1
        let scale = initialContentScale
        windows[handle] = WindowGeometry(
            x: request.x ?? 0,
            y: request.y ?? 0,
            width: request.width,
            height: request.height,
            framebufferWidth: Int((Double(request.width) * scale).rounded()),
            framebufferHeight: Int((Double(request.height) * scale).rounded()),
            contentScale: scale,
            screenCoordinatesPerPoint: initialScreenCoordinatesPerPoint,
            isVisible: request.isVisible,
            isDecorated: request.isDecorated,
            isResizable: request.isResizable,
            isFloating: request.isFloating,
        )
        titles[handle] = request.title
        return handle
    }

    func destroyWindow(_ window: WindowHandle) {
        calls.append(.destroyWindow(window))
        log.append("destroyWindow")
        destroyed.append(window)
        if current == window { current = nil }
        windows[window] = nil
        sinks[window] = nil
    }

    func setTitle(_ title: String, of window: WindowHandle) {
        calls.append(.setTitle(title, window))
        titles[window] = title
    }

    func setPosition(_ x: Int, _ y: Int, of window: WindowHandle) {
        calls.append(.setPosition(x, y, window))
        windows[window]?.x = x
        windows[window]?.y = y
    }

    func setSize(_ width: Int, _ height: Int, of window: WindowHandle) {
        calls.append(.setSize(width, height, window))
        guard var geometry = windows[window] else { return }
        geometry.width = width
        geometry.height = height
        geometry.framebufferWidth = Int((Double(width) * geometry.contentScale).rounded())
        geometry.framebufferHeight = Int((Double(height) * geometry.contentScale).rounded())
        windows[window] = geometry
    }

    func setSizeLimits(min: (width: Int, height: Int)?, max: (width: Int, height: Int)?, of window: WindowHandle) {
        calls.append(.setSizeLimits(min: min.map { [$0.width, $0.height] }, max: max.map { [$0.width, $0.height] }, window))
    }

    func setAttribute(_ attribute: WindowAttribute, _ value: Bool, of window: WindowHandle) {
        calls.append(.setAttribute(attribute, value, window))
        switch attribute {
        case .visible: windows[window]?.isVisible = value
        case .decorated: windows[window]?.isDecorated = value
        case .resizable: windows[window]?.isResizable = value
        case .floating: windows[window]?.isFloating = value
        case .maximized: windows[window]?.isMaximized = value
        case .miniaturized: windows[window]?.isMiniaturized = value
        case .focused: windows[window]?.isFocused = value
        }
    }

    func setCursor(_ style: CursorStyle, of window: WindowHandle) {
        calls.append(.setCursor(style, window))
        cursors[window] = style
    }

    func geometry(of window: WindowHandle) -> WindowGeometry {
        windows[window] ?? WindowGeometry()
    }

    func shouldClose(_ window: WindowHandle) -> Bool {
        closing.contains(window)
    }

    func setShouldClose(_ value: Bool, of window: WindowHandle) {
        if value { closing.insert(window) } else { closing.remove(window) }
    }

    func currentContext() -> WindowHandle? {
        current
    }

    func makeContextCurrent(_ window: WindowHandle?) {
        makeCurrentCalls += 1
        log.append("makeCurrent \(window.map { String($0.id) } ?? "nil")")
        if switchesSucceed { current = window }
    }

    func loadGraphics() -> Bool {
        loaderSucceeds
    }

    func swapBuffers(of _: WindowHandle) {
        swapCount += 1
    }

    func setSwapInterval(_: Int) {}

    func displays() -> [DisplayInfo] {
        monitors
    }

    func waitEvents(timeout: Double?) {
        calls.append(.waitEvents(timeout))
        onWaitEvents?(timeout)
    }

    nonisolated func postEmptyEvent() {
        posts.withLock { $0 += 1 }
    }

    func setEventSink(_ sink: any WindowEventSink?, for window: WindowHandle) {
        calls.append(.setEventSink(window, installed: sink != nil))
        sinks[window] = sink
    }

    // MARK: Driving events

    /// Changes how many screen coordinates one point covers for `window`, as moving it to another monitor would.
    func setScreenCoordinatesPerPoint(_ value: Double, of window: WindowHandle) {
        windows[window]?.screenCoordinatesPerPoint = value
    }

    /// Updates the fake window and reports a state change to its sink, as the real system would.
    func fire(_ event: WindowStateEvent, for window: WindowHandle) {
        switch event {
        case let .moved(x, y):
            windows[window]?.x = x
            windows[window]?.y = y
        case let .resized(width, height):
            windows[window]?.width = width
            windows[window]?.height = height
        case let .framebufferResized(width, height):
            windows[window]?.framebufferWidth = width
            windows[window]?.framebufferHeight = height
        case let .contentScaleChanged(scale):
            windows[window]?.contentScale = scale
        case let .focusChanged(focused):
            windows[window]?.isFocused = focused
        case let .miniaturizedChanged(value):
            windows[window]?.isMiniaturized = value
        case let .maximizedChanged(value):
            windows[window]?.isMaximized = value
        case .closeRequested, .refreshRequested:
            break
        }
        sinks[window]?.window(window, didChange: event)
    }

    /// Reports an input event to the sink of `window`.
    func fire(_ event: InputEvent, for window: WindowHandle) {
        sinks[window]?.window(window, didReceive: event)
    }

    func hasSink(for window: WindowHandle) -> Bool {
        sinks[window] != nil
    }

    /// The calls of one kind, to keep assertions short.
    func createRequests() -> [WindowRequest] {
        calls.compactMap { if case let .createWindow(request) = $0 { request } else { nil } }
    }
}

/// A sink that stores what it received.
@MainActor
final class RecordingWindowSink: WindowEventSink {
    private(set) var stateEvents: [(WindowHandle, WindowStateEvent)] = []
    private(set) var inputEvents: [(WindowHandle, InputEvent)] = []

    func window(_ window: WindowHandle, didChange event: WindowStateEvent) {
        stateEvents.append((window, event))
    }

    func window(_ window: WindowHandle, didReceive event: InputEvent) {
        inputEvents.append((window, event))
    }
}

/// Window resources that log the order of the deletions into the system's log.
@MainActor
final class RecordingWindowResources: Rendering.OpenGL.WindowResources {
    let system: FakeWindowSystem

    init(system: FakeWindowSystem) {
        self.system = system
    }

    func invalidateShaders() { system.log.append("shaders") }
    func deleteTextures() { system.log.append("textures") }
    func deleteFramebuffers() { system.log.append("fbos") }
    func deleteBatches() { system.log.append("batches") }
}

extension WindowHandle {
    /// Handles that stand for windows in the context tests.
    static let a = WindowHandle(id: 0xA0)
    static let b = WindowHandle(id: 0xB0)
}
