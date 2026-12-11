//
// _Window.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Jan 18, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import OpenSpatial

@MainActor
class _Window: HostingWindow, WindowLoopWindow, WindowEventSink {
    var id: String = UUID().uuidString
    let handle: WindowHandle

    /// The platform that owns the window system this window lives in.
    private let platform: Windowing.GLFW.Platform

    private var system: any WindowSystem { platform.system }

    /// The title as last set; the window system does not read it back.
    private var currentTitle = ""

    /// A Boolean value indicating whether the GLFW window has been destroyed.
    private var isDestroyed: Bool = false

    var environmentValues: EnvironmentValues?

    /// What the window system last said about the window. ``window(_:didChange:)`` is its only writer.
    private(set) var state: WindowState

    /// `true` when ``state`` changed since the loop last read it.
    private(set) var isDirty = false

    /// Hands the state to the loop and marks it as read.
    func takeState() -> WindowState {
        isDirty = false
        return state
    }

    /// Creates a window with an OpenGL 3.3 core context.
    ///
    /// - Throws: ``Windowing/GLFW/Platform/Error`` when the window system cannot start or cannot create the window.
    convenience init(
        frame: Rect3D, platform: Windowing.GLFW.Platform = .shared,
        requirements: RenderRequirements = Rendering.OpenGL.Renderer.requirements,
    ) throws(Windowing.GLFW.Platform.Error) {
        var request = WindowRequest(
            title: "_Window", width: Int(frame.size.width), height: Int(frame.size.height),
            isVisible: true,
        )
        request.apply(requirements)
        try self.init(request: request, platform: platform)
    }

    /// Creates a window as `request` says: hidden when `request.isVisible` is false, until ``orderFront(_:)`` shows it.
    ///
    /// - Throws: ``Windowing/GLFW/Platform/Error`` when the window system cannot start or cannot create the window.
    init(request: WindowRequest, platform: Windowing.GLFW.Platform = .shared) throws(Windowing.GLFW
        .Platform.Error)
    {
        frame = Rect3D(
            origin: Point3D(x: Double(request.x ?? 0), y: Double(request.y ?? 0)),
            size: Size3D(width: Double(request.width), height: Double(request.height)),
        )
        self.platform = platform
        try platform.acquire()
        do {
            handle = try platform.createWindow(request)
        } catch {
            platform.release()
            throw error
        }
        currentTitle = request.title
        state = WindowState(platform.system.geometry(of: handle))
        makeContextCurrent()
        platform.system.setEventSink(self, for: handle)
    }

    @MainActor deinit {
        destroy()
    }

    // MARK: - Configuring the Window’s Content

    var contentView: any WindowContent? {
        didSet {
            oldValue?.window = nil
            contentView?.screenCoordinatesPerPoint = state.screenCoordinatesPerPoint
            contentView?.frame = frame
            contentView?.window = self
            contentView?.viewDidMoveToWindow()
        }
    }

    // MARK: - Sizing Windows

    /// The window’s frame rectangle in screen coordinates, including the title bar.
    var frame: Rect3D {
        willSet {
            contentView?.frame = newValue
        }
    }

    // MARK: - Managing Window Visibility and Occlusion State

    /// Removes the window from the screen list, which hides the window.
    func orderOut(_: Any?) {
        hide()
    }

    /// Moves the window to the back of its level in the screen list, without changing either the key window or the main window.
    func orderBack(_: Any?) {}

    /// Moves the window to the front of its level in the screen list, without changing either the key window or the main window.
    func orderFront(_: Any?) {
        show()
    }

    // MARK: - Managing Window Layers

    /// A Boolean value that indicates whether the window is visible onscreen (even when it's obscured by other windows).
    var isVisible: Bool {
        guard !isDestroyed else { return false }
        return system.geometry(of: handle).isVisible
    }

    // MARK: - Managing Key Status

    /// A Boolean value that indicates whether the window is the key window for the application.
    var isKeyWindow: Bool = false {
        didSet {
            if isKeyWindow, !oldValue {
                becomeKey()
            } else if !isKeyWindow, oldValue {
                resignKey()
            }
        }
    }

    /// A Boolean value that indicates whether the window can become the key window.
    var canBecomeKey: Bool = true

    /// Makes the window the key window.
    func makeKey() {
        guard canBecomeKey else { return }
        isKeyWindow = true
        try? makeContextCurrent()
    }

    /// Moves the window to the front of the screen list, within its level, and makes it the key window; that is, it shows the window.
    func makeKeyAndOrderFront(_ sender: Any?) {
        makeKey()
        orderFront(sender)
    }

    /// Informs the window that it has become the key window.
    func becomeKey() {}

    /// Resigns the window’s key window status.
    func resignKey() {}

    // MARK: - Managing Main Status

    /// A Boolean value that indicates whether the window is the application's main window.
    private(set) var isMainWindow: Bool = false {
        didSet {
            if isMainWindow, !oldValue {
                becomeMain()
            } else if !isMainWindow, oldValue {
                resignMain()
            }
        }
    }

    /// A Boolean value that indicates whether the window can become the application’s main window.
    private(set) var canBecomeMain: Bool = true

    /// Makes the window the main window.
    func makeMain() {
        guard canBecomeMain else { return }
        isMainWindow = true
    }

    /// Informs the window that it has become the main window.
    func becomeMain() {}

    /// Resigns the window’s main window status.
    func resignMain() {}

    // MARK: - Drawing Windows

    /// Passes a display message down the window’s view hierarchy, thus redrawing all views within the window.
    func display() {
        contentView?.display()
    }

    /// Passes a display message down the window’s view hierarchy, thus redrawing all views that need displaying.
    func displayIfNeeded() {
        if viewsNeedDisplay {
            display()
        }
    }

    /// A Boolean value that indicates whether any of the window’s views need to be displayed.
    var viewsNeedDisplay: Bool {
        get { contentView?.needsDisplay ?? false }
        set { contentView?.needsDisplay = newValue }
    }

    /// A Boolean value that indicates whether the window allows multithreaded view drawing.
    var allowsConcurrentViewDrawing: Bool = false

    // MARK: - Updating Windows

    /// Updates the window.
    func update() {
        // Don't process updates for destroyed windows
        guard !isDestroyed else { return }

        if isShouldClose {
            destroy()
        }
    }

    /// A Boolean value that indicates whether the window is still on screen and has not been asked to close.
    var isOpen: Bool {
        !isDestroyed && !system.shouldClose(handle)
    }

    // MARK: - Closing Windows

    /// A Boolean value that indicates whether the window is released when it receives the close message.
    var isReleasedWhenClosed: Bool = false

    /// A Boolean value that indicates whether the window should close.
    var isShouldClose: Bool {
        guard !isDestroyed else { return true }
        return system.shouldClose(handle)
    }

    /// Simulates the user clicking the close button by momentarily highlighting the button and then closing the window.
    func performClose(_: Any?) {
        close()
    }

    /// Removes the window from the screen.
    func close() {
        guard !isDestroyed else { return }
        system.setShouldClose(true, of: handle)
    }

    // MARK: - Minimizing Windows

    /// A Boolean value that indicates whether the window is minimized.
    var isMiniaturized: Bool { state.isMiniaturized }

    /// Simulates the user clicking the minimize button by momentarily highlighting the button, then minimizing the window.
    func performMiniaturize(_ sender: Any?) {
        miniaturize(sender)
    }

    /// Removes the window from the screen list and displays the minimized window in the Dock.
    func miniaturize(_: Any?) {
        guard !isDestroyed else { return }
        system.setAttribute(.miniaturized, true, of: handle)
    }

    /// De-minimizes the window.
    func deminiaturize(_: Any?) {
        guard !isDestroyed else { return }
        system.setAttribute(.miniaturized, false, of: handle)
    }

    // MARK: - Managing Titles

    /// The string that appears in the title bar of the window or the path to the represented file.
    var title: String {
        get {
            guard !isDestroyed else { return "" }
            return currentTitle
        }
        set {
            guard !isDestroyed else { return }
            currentTitle = newValue
            system.setTitle(newValue, of: handle)
        }
    }

    // MARK: - GLFW Function(s)

    private func makeContextCurrent() {
        guard !isDestroyed else { return }
        platform.makeCurrent(handle)
        // Wait for the display's refresh, so the loop does not draw faster than the screen shows.
        swapInterval(1)
    }

    /// Destroys the GLFW window. Safe to call multiple times.
    ///
    /// The GL resources of the content view are deleted first, while the window's context is current.
    func destroy() {
        guard !isDestroyed else { return }
        isDestroyed = true
        let resources = (contentView as? any Rendering.OpenGL.WindowResourceOwner)?.windowResources ?? []
        platform.destroy(handle, resources: resources)
        platform.release()
    }

    // MARK: - HostingWindow

    /// Chooses the window that is drawn into, and only switches contexts when it must.
    func makeCurrent() throws(RenderingError) {
        guard !isDestroyed else { throw .surfaceUnavailable("the window was destroyed") }
        do throws(Windowing.GLFW.Platform.Error) {
            try platform.select(handle)
        } catch {
            throw .surfaceUnavailable("the window's context could not be made current")
        }
    }

    var pixelSize: (width: Int, height: Int) { framebufferSize }

    func present() { swapBuffers() }

    func setSwapInterval(_ interval: Int) { swapInterval(interval) }

    var framebufferSize: (width: Int, height: Int) {
        guard !isDestroyed else { return (0, 0) }
        let geometry = system.geometry(of: handle)
        return (geometry.framebufferWidth, geometry.framebufferHeight)
    }

    var windowSize: (width: Int, height: Int) {
        guard !isDestroyed else { return (0, 0) }
        let geometry = system.geometry(of: handle)
        return (geometry.width, geometry.height)
    }

    var contentScaleX: Double? {
        guard !isDestroyed else { return nil }
        let scale = system.geometry(of: handle).contentScale
        return scale > 0 ? scale : nil
    }

    private func hide() {
        guard !isDestroyed else { return }
        system.setAttribute(.visible, false, of: handle)
    }

    private func show() {
        guard !isDestroyed else { return }
        system.setAttribute(.visible, true, of: handle)
    }

    func swapBuffers() {
        guard !isDestroyed else { return }
        system.swapBuffers(of: handle)
    }

    private func swapInterval(_ interval: Int) {
        guard !isDestroyed else { return }
        system.setSwapInterval(interval)
    }

    func pollEvents() {
        // pollEvents is global, doesn't need destroyed check
        system.waitEvents(timeout: 0)
    }

    private func waitEvents() {
        // waitEvents is global, doesn't need destroyed check
        system.waitEvents(timeout: nil)
    }

    // MARK: - WindowEventSink

    func window(_: WindowHandle, didChange event: WindowStateEvent) {
        guard !isDestroyed else { return }
        if state.apply(event) { isDirty = true }
        if case .contentScaleChanged = event { screenCoordinatesPerPointDidChange() }
        switch event {
        case let .resized(width, height):
            frame = Rect3D(
                origin: frame.origin, size: Size3D(width: Double(width), height: Double(height)),
            )
        case let .moved(x, y):
            frame = Rect3D(origin: Point3D(x: Double(x), y: Double(y)), size: frame.size)
        case let .framebufferResized(width, height):
            framebufferSizeDidChange(width: width, height: height)
        case let .contentScaleChanged(scale):
            contentScaleDidChange(x: scale)
        case .refreshRequested:
            viewsNeedDisplay = true
            displayIfNeeded()
        case .focusChanged, .maximizedChanged, .miniaturizedChanged, .closeRequested:
            break
        }
    }

    func window(_: WindowHandle, didReceive event: InputEvent) {
        guard !isDestroyed else { return }
        let event = event.inPoints(screenCoordinatesPerPoint: state.screenCoordinatesPerPoint)
        // Input is an ordered queue and nothing is dropped, except that a cursor movement replaces the one right before it:
        // only the last position matters, and no click or key is between the two.
        if case .pointerMoved = event, case .pointerMoved? = inputQueue.last {
            inputQueue[inputQueue.count - 1] = event
        } else {
            inputQueue.append(event)
        }
    }

    /// The input events that arrived since the loop last took them, in order.
    private(set) var inputQueue: [InputEvent] = []

    /// Hands the queued input to the loop and empties the queue.
    func takeInput() -> [InputEvent] {
        defer { inputQueue.removeAll() }
        return inputQueue
    }

    private func framebufferSizeDidChange(width: Int, height: Int) {
        guard let target = contentView as? any FramebufferResizeTarget else { return }
        Windowing.GLFW.FramebufferResize.framebufferSizeChanged(width: width, height: height, on: target)
    }

    /// The window moved to a display with another scale: the points the graph lays out in change size.
    private func screenCoordinatesPerPointDidChange() {
        let factor = system.geometry(of: handle).screenCoordinatesPerPoint
        guard factor != state.screenCoordinatesPerPoint else { return }
        state.screenCoordinatesPerPoint = factor
        isDirty = true
        contentView?.screenCoordinatesPerPoint = factor
    }

    private func contentScaleDidChange(x: Double) {
        guard let target = contentView as? any FramebufferResizeTarget else { return }
        Windowing.GLFW.FramebufferResize.contentScaleChanged(x: x, windowWidth: windowSize.width, on: target)
    }
}
