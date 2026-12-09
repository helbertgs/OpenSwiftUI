//
// _Window.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Jan 18, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@preconcurrency 
import OpenGLAD
import OpenGLFW
import OpenSpatial
import Foundation

@MainActor 
class _Window : Responder, HostingWindow, WindowLoopWindow {

    var id: String = UUID().uuidString
    private let pointer: OpaquePointer

    /// A Boolean value indicating whether the GLFW window has been destroyed.
    private var isDestroyed: Bool = false

    var environmentValues: EnvironmentValues?

    /// Creates a window with an OpenGL 3.3 core context.
    ///
    /// - Throws: ``GLFWPlatform/Error`` when GLFW cannot start, cannot create the window, or the OpenGL loader fails.
    init(frame: Rect3D) throws(GLFWPlatform.Error) {
        self.frame = frame
        try GLFWPlatform.shared.acquire()
        do {
            self.pointer = try GLFWPlatform.shared.createWindow(
                width: Int(frame.size.width),
                height: Int(frame.size.height),
                title: "_Window"
            )
        } catch {
            GLFWPlatform.shared.release()
            throw error
        }
        super.init()
        do {
            try self.setupCallbacks()
        } catch {
            destroy()
            throw error
        }
    }

    @MainActor deinit {
        destroy()
    }

    // MARK: - Configuring the Window’s Content

    var contentView: _View? {
        didSet {
            oldValue?.window = nil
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
    func orderOut(_ sender: Any?) {
        hide()
    }

    /// Moves the window to the back of its level in the screen list, without changing either the key window or the main window.
    func orderBack(_ sender: Any?) {
    }

    /// Moves the window to the front of its level in the screen list, without changing either the key window or the main window.
    func orderFront(_ sender: Any?) {
        show()
    }
    
    // MARK: - Managing Window Layers

    /// A Boolean value that indicates whether the window is visible onscreen (even when it's obscured by other windows).
    var isVisible: Bool {
        guard !isDestroyed else { return false }
        return glfwGetWindowAttrib(pointer, GLFW_VISIBLE) == GLFW_TRUE
    }

    // MARK: - Managing Key Status

    /// A Boolean value that indicates whether the window is the key window for the application.
    var isKeyWindow: Bool = false {
        didSet { 
            if isKeyWindow && !oldValue {
                becomeKey()
            } else if !isKeyWindow && oldValue {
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
    func becomeKey() {
    }

    /// Resigns the window’s key window status.
    func resignKey() {
    }

    // MARK: - Managing Main Status
    
    /// A Boolean value that indicates whether the window is the application's main window.
    private(set) var isMainWindow: Bool = false {
        didSet {
            if isMainWindow && !oldValue {
                becomeMain()
            } else if !isMainWindow && oldValue {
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
    func becomeMain() { }
    
    /// Resigns the window’s main window status.
    func resignMain() { }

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
        !isDestroyed && glfwWindowShouldClose(pointer) != GLFW_TRUE
    }

    // MARK: - Closing Windows

    /// A Boolean value that indicates whether the window is released when it receives the close message.
    var isReleasedWhenClosed: Bool = false

    /// A Boolean value that indicates whether the window should close.
    var isShouldClose: Bool {
        guard !isDestroyed else { return true }
        return glfwWindowShouldClose(pointer) == GLFW_TRUE
    }

    /// Simulates the user clicking the close button by momentarily highlighting the button and then closing the window.
    func performClose(_ sender: Any?) {
        close()
    }
    
    /// Removes the window from the screen.
    func close() {
        guard !isDestroyed else { return }
        glfwSetWindowShouldClose(pointer, GLFW_TRUE)
    }

    // MARK: - Minimizing Windows

    /// A Boolean value that indicates whether the window is minimized.
    private(set) var isMiniaturized: Bool = false

    /// Simulates the user clicking the minimize button by momentarily highlighting the button, then minimizing the window.
    func performMiniaturize(_ sender: Any?) {
        miniaturize(sender)
    }

    /// Removes the window from the screen list and displays the minimized window in the Dock.
    func miniaturize(_ sender: Any?) {
        guard !isDestroyed else { return }
        glfwIconifyWindow(pointer)
    }

    /// De-minimizes the window.
    func deminiaturize(_ sender: Any?) {
        guard !isDestroyed else { return }
        glfwRestoreWindow(pointer)
    }

    // MARK: - Managing Titles
    
    /// The string that appears in the title bar of the window or the path to the represented file.
    var title: String { 
        get { 
            guard !isDestroyed else { return "" }
            if let cString = glfwGetWindowTitle(pointer) {
                return String(cString: cString)
            }
            return ""
        } set {
            guard !isDestroyed else { return }
            glfwSetWindowTitle(pointer, newValue)
        }
    }

    // MARK: - Accessing Screen Information

    /// The screen the window is on.
    var screen: Screen? {
        guard !isDestroyed else { return nil }
        guard let monitor = glfwGetWindowMonitor(pointer) else {
            return nil
        }

        return Screen(monitor)
    }

    // MARK: - GLFW Function(s)

    private func makeContextCurrent() throws(GLFWPlatform.Error) {
        guard !isDestroyed else { return }
        try GLFWPlatform.shared.makeCurrent(pointer)
        // Wait for the display's refresh, so the loop does not draw faster than the screen shows.
        swapInterval(1)
    }

    /// Destroys the GLFW window. Safe to call multiple times.
    ///
    /// The GL resources of the content view are deleted first, while the window's context is current.
    func destroy() {
        guard !isDestroyed else { return }
        isDestroyed = true
        let resources = (contentView as? any GLWindowResourceOwner)?.windowResources ?? []
        GLFWWindowTeardown(selector: Self.contextSelector).destroy(pointer, resources: resources)
        GLFWPlatform.shared.release()
    }

    // MARK: - HostingWindow

    /// Chooses the window that is drawn into, and only switches contexts when it must.
    static let contextSelector = GLFWContextSelector()

    func selectContext() throws(GLFWContextSelectionError) {
        guard !isDestroyed else { throw .selectionFailed }
        try Self.contextSelector.select(pointer)
    }

    var framebufferSize: (width: Int, height: Int) {
        guard !isDestroyed else { return (0, 0) }
        var width: Int32 = 0, height: Int32 = 0
        glfwGetFramebufferSize(pointer, &width, &height)
        return (Int(width), Int(height))
    }

    var windowSize: (width: Int, height: Int) {
        guard !isDestroyed else { return (0, 0) }
        var width: Int32 = 0, height: Int32 = 0
        glfwGetWindowSize(pointer, &width, &height)
        return (Int(width), Int(height))
    }

    var contentScaleX: Double? {
        guard !isDestroyed else { return nil }
        var x: Float = 0, y: Float = 0
        glfwGetWindowContentScale(pointer, &x, &y)
        return x > 0 ? Double(x) : nil
    }

    private func hide() {
        guard !isDestroyed else { return }
        glfwHideWindow(pointer)
    }

    private func show() {
        guard !isDestroyed else { return }
        glfwShowWindow(pointer)
    }

    func swapBuffers() {
        guard !isDestroyed else { return }
        glfwSwapBuffers(pointer)
    }

    private func swapInterval(_ interval: Int) {
        guard !isDestroyed else { return }
        glfwSwapInterval(Int32(interval))
    }

    func pollEvents() {
        // pollEvents is global, doesn't need destroyed check
        glfwPollEvents()
    }

    private func waitEvents() {
        // waitEvents is global, doesn't need destroyed check
        glfwWaitEvents()
    }

    func clear() {
        glad_glClearColor(0.2, 0.3, 0.3, 1.0)
        glad_glClear(UInt32(GL_COLOR_BUFFER_BIT))
    }

    // MARK: - GLFW Callbacks

    /// Sets up the callbacks for the window.
    private func setupCallbacks() throws(GLFWPlatform.Error) {
        try makeContextCurrent()
        setupUserPointer()
        setWindowCloseCallback()
        setWindowSizeCallback()
        setFramebufferSizeCallback()
        setWindowContentScaleCallback()
        setWindowPosCallback()
        setWindowIconifyCallback()
        setWindowMaximizeCallback()
        setWindowFocusCallback()
        setWindowRefreshCallback()
    }

    /// Sets up the user pointer for the window.
    private func setupUserPointer() {
        glfwSetWindowUserPointer(pointer, Unmanaged.passUnretained(self).toOpaque())
    }

    /// Sets the close callback of the window.
    private func setWindowCloseCallback() {
        glfwSetWindowCloseCallback(pointer) { pointer in
            let _ = Unmanaged<_Window>.fromOpaque(glfwGetWindowUserPointer(pointer)).takeUnretainedValue()
        }
    }

    /// Sets the size callback of the window.
    private func setWindowSizeCallback() {
        glfwSetWindowSizeCallback(pointer) { pointer, width, height in
            let window = Unmanaged<_Window>.fromOpaque(glfwGetWindowUserPointer(pointer)).takeUnretainedValue()
            let newSize = Size3D(width: Double(width), height: Double(height))
            window.frame = Rect3D(origin: window.frame.origin, size: newSize)
        }
    }

    /// Sets the framebuffer size callback of the window.
    private func setFramebufferSizeCallback() {
        glfwSetFramebufferSizeCallback(pointer) { pointer, width, height in
            let window = Unmanaged<_Window>.fromOpaque(glfwGetWindowUserPointer(pointer)).takeUnretainedValue()
            window.framebufferSizeDidChange(width: Int(width), height: Int(height))
        }
    }

    /// Sets the content scale callback of the window.
    private func setWindowContentScaleCallback() {
        glfwSetWindowContentScaleCallback(pointer) { pointer, xScale, _ in
            let window = Unmanaged<_Window>.fromOpaque(glfwGetWindowUserPointer(pointer)).takeUnretainedValue()
            window.contentScaleDidChange(x: Double(xScale))
        }
    }

    private func framebufferSizeDidChange(width: Int, height: Int) {
        guard let target = contentView as? any FramebufferResizeTarget else { return }
        GLFWFramebufferResize.framebufferSizeChanged(width: width, height: height, on: target)
    }

    private func contentScaleDidChange(x: Double) {
        guard let target = contentView as? any FramebufferResizeTarget else { return }
        GLFWFramebufferResize.contentScaleChanged(x: x, windowWidth: windowSize.width, on: target)
    }

    /// Sets the position callback of the window.
    private func setWindowPosCallback() {
        glfwSetWindowPosCallback(pointer) { pointer, x, y in
            let window = Unmanaged<_Window>.fromOpaque(glfwGetWindowUserPointer(pointer)).takeUnretainedValue()
            window.frame = Rect3D(origin: Point3D(x: Double(x), y: Double(y)), size: window.frame.size)
        }
    }

    /// Sets the iconify callback of the window.
    private func setWindowIconifyCallback() {
        glfwSetWindowIconifyCallback(pointer) { pointer, iconified in
            let window = Unmanaged<_Window>.fromOpaque(glfwGetWindowUserPointer(pointer)).takeUnretainedValue()
            let wasMiniaturized = window.isMiniaturized
            let isNowMiniaturized = iconified == GLFW_TRUE
            
            if isNowMiniaturized && !wasMiniaturized {
                window.isMiniaturized = true
            } else if !isNowMiniaturized && wasMiniaturized {
                window.isMiniaturized = false
            }
        }
    }

    /// Sets the maximize callback of the window.
    private func setWindowMaximizeCallback() {
        glfwSetWindowMaximizeCallback(pointer) { pointer, maximized in
            let _ = Unmanaged<_Window>.fromOpaque(glfwGetWindowUserPointer(pointer)).takeUnretainedValue()
        }
    }

    /// Sets the focus callback of the window.
    private func setWindowFocusCallback() {
        glfwSetWindowFocusCallback(pointer) { pointer, focused in
            let _ = Unmanaged<_Window>.fromOpaque(glfwGetWindowUserPointer(pointer)).takeUnretainedValue()
        }
    }

    /// Draws again when the system asks for it. While the user drags a window edge on some platforms the event loop is stuck in a
    /// modal loop and only this callback runs.
    private func setWindowRefreshCallback() {
        glfwSetWindowRefreshCallback(pointer) { pointer in
            let window = Unmanaged<_Window>.fromOpaque(glfwGetWindowUserPointer(pointer)).takeUnretainedValue()
            window.viewsNeedDisplay = true
            window.displayIfNeeded()
        }
    }
}
