//
// _HostingView.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
@preconcurrency
import OpenGLFW
import OpenSpatial

/// The window a ``_HostingView`` draws into.
@MainActor
protocol HostingWindow : AnyObject {

    /// Makes the window's context current unless it already is.
    func selectContext() throws(GLFWContextSelectionError)

    /// Shows the frame that was drawn.
    func swapBuffers()

    /// The framebuffer size in pixels.
    var framebufferSize: (width: Int, height: Int) { get }

    /// The window size in screen coordinates.
    var windowSize: (width: Int, height: Int) { get }

    /// The x value of the window's content scale, or `nil` when GLFW cannot tell.
    var contentScaleX: Double? { get }
}

/// A view that owns GL objects, which the window deletes before it is destroyed.
@MainActor
protocol GLWindowResourceOwner : AnyObject {
    var windowResources: [any GLWindowResources] { get }
}

/// The content view of a ``_Window``: it renders the `DisplayList` of its ``viewGraph`` with ``GLRenderer`` into the window.
///
/// The root transform of every frame is `scale(displayScale)`: the list is in points and the framebuffer in pixels.
/// ``render(_:)`` replaces the graph with one fixed list (the rendering demo, tests).
///
/// A frame is drawn only when something asked for it. ``invalidate()`` marks the view as needing display and wakes the event
/// loop with `glfwPostEmptyEvent()`. The loop then calls ``display()`` through ``_Window/displayIfNeeded()``, which asks the
/// graph for its list and draws it only when the list, the size or the scale changed since the last frame that was drawn.
@MainActor
final class _HostingView<Content: View> : _View, ViewRendererHost, FramebufferResizeTarget, GLWindowResourceOwner {

    /// The view this host renders.
    let rootView: Content

    /// The graph of ``rootView``. Its outputs are what the host renders.
    let viewGraph: ViewGraph

    /// The display list drawn by the next frame.
    private(set) var displayList = DisplayList()

    /// Device pixels per point.
    var displayScale: Double = 1 {
        didSet { if displayScale != oldValue { needsDisplay = true } }
    }

    /// What the last frame that was drawn showed. A new frame is drawn only when this differs.
    private struct DrawnFrame : Equatable {
        var version: DisplayList.Version?
        var pixelSize: [Int]
        var scale: Double
    }

    private var drawn: DrawnFrame?

    /// The version of the graph's list that ``displayList`` holds. `nil` when the list was given with ``render(_:)``.
    private var graphVersion: DisplayList.Version?

    /// Whether the graph is asked for the list. ``render(_:)`` turns it off: the given list is drawn as it is.
    private var usesViewGraph = true

    /// The time given to the graph, which advances by the interval of every frame.
    private var graphTime = 0.0

    /// The window size is the size the graph proposes to its root view.
    override var frame: Rect3D {
        didSet {
            guard frame.size != oldValue.size else { return }
            viewGraph.setProposedSize(frame.size)
            needsDisplay = true
        }
    }

    /// The framebuffer size in pixels. Zero until the view is in a window and has a size.
    var framebufferPixelSize = (width: 0, height: 0)

    /// Whether a frame is being rendered right now.
    private(set) var isRendering = false

    /// How many frames were presented.
    private(set) var frameCount = 0

    /// The failure of the last frame, or `nil` when it succeeded.
    private(set) var lastError: RenderingError?

    /// The renderer, created with the first frame because its objects need the window's context.
    private(set) var renderer: GLRenderer?

    /// Makes the renderer. Tests replace it with one that uses a fake device.
    var rendererFactory: () throws(RenderingError) -> GLRenderer = { () throws(RenderingError) -> GLRenderer in try GLRenderer() }

    /// Wakes the event loop. `glfwPostEmptyEvent` by default; tests replace it.
    var postEmptyEvent: @MainActor () -> Void = { glfwPostEmptyEvent() }

    /// Reports a failed frame. Standard error by default.
    var reportFailure: @MainActor (RenderingError) -> Void = { error in
        FileHandle.standardError.write(Data("OpenSwiftUI: rendering failed: \(error)\n".utf8))
    }

    /// The window to draw into when the view is not a window's content view (tests).
    var surfaceOverride: (any HostingWindow)?

    private var surface: (any HostingWindow)? {
        surfaceOverride ?? window
    }

    /// Creates a host that renders `rootView`, proposing it the size of `frame`.
    ///
    /// - Parameters:
    ///   - rootView: The view to render.
    ///   - frame: The frame of the host in its window.
    ///   - environment: The environment at the root of the view.
    init(rootView: Content, frame: Rect3D, environment: EnvironmentValues = EnvironmentValues()) {
        self.rootView = rootView
        self.viewGraph = ViewGraph(rootView: rootView, environment: environment, size: frame.size)
        super.init(frame: frame)
        viewGraph.rendererHost = self
        connect(viewGraph.graph)
    }

    // MARK: Graph

    /// Wires the graph's change notification to ``invalidate()``.
    func connect(_ graph: Graph) {
        graph.onNeedsUpdate = { [weak self] in self?.invalidate() }
    }

    // MARK: ViewRendererHost

    /// Marks the view as needing display and wakes the event loop.
    func invalidate() {
        needsDisplay = true
        postEmptyEvent()
    }

    /// Stores `list` and marks the view as needing display. The frame is drawn by the event loop, not here.
    ///
    /// From now on the host draws `list` instead of what its graph produces, and draws it for every request.
    func render(_ list: DisplayList) {
        usesViewGraph = false
        graphVersion = nil
        displayList = list
        needsDisplay = true
    }

    /// Renders one frame.
    ///
    /// With `updateDisplayList` the graph is brought up to date and asked for its list. The frame is drawn only if
    /// that list (its version), the framebuffer size or the `displayScale` differ from the last frame drawn;
    /// otherwise the call returns without any GL work.
    func render(interval: Double, updateDisplayList: Bool, targetTimestamp: Double?) {
        needsDisplay = false
        if usesViewGraph && updateDisplayList {
            graphTime += max(interval, 0)
            // The graph reads the scale from its environment (`pixelLength`, images).
            var environment = viewGraph.data.environment
            if environment.displayScale != displayScale {
                environment.displayScale = displayScale
                viewGraph.setEnvironment(environment)
            }
            viewGraph.updateOutputs(at: graphTime)
            let (list, version) = viewGraph.displayList()
            if version != graphVersion {
                graphVersion = version
                displayList = list
            }
        }
        if usesViewGraph, let drawn, drawn == currentFrame {
            return
        }
        drawFrame()
    }

    private var currentFrame: DrawnFrame {
        DrawnFrame(version: graphVersion, pixelSize: [framebufferPixelSize.width, framebufferPixelSize.height], scale: displayScale)
    }

    // MARK: Drawing

    /// Draws a frame when the view needs display.
    override func display() {
        guard needsDisplay else { return }
        render(interval: 0, updateDisplayList: true, targetTimestamp: nil)
    }

    private func drawFrame() {
        guard !isRendering, let surface else { return }
        isRendering = true
        defer { isRendering = false }
        do throws(RenderingError) {
            do throws(GLFWContextSelectionError) {
                try surface.selectContext()
            } catch {
                throw .unsupported("the window's OpenGL context could not be selected")
            }
            if framebufferPixelSize.width <= 0 || framebufferPixelSize.height <= 0 {
                framebufferPixelSize = surface.framebufferSize
            }
            if renderer == nil {
                renderer = try rendererFactory()
            }
            try renderer!.render(
                displayList, pixelWidth: framebufferPixelSize.width, pixelHeight: framebufferPixelSize.height, scale: displayScale
            )
            renderer!.present()
            surface.swapBuffers()
            frameCount += 1
            lastError = nil
            drawn = currentFrame
        } catch {
            lastError = error
            reportFailure(error)
        }
    }

    // MARK: Window

    /// Reads the size and the scale from the window the view was put into.
    override func viewDidMoveToWindow() {
        guard let surface else { return }
        framebufferPixelSize = surface.framebufferSize
        displayScale = WindowScale.displayScale(
            contentScaleX: surface.contentScaleX, framebufferWidth: surface.framebufferSize.width, windowWidth: surface.windowSize.width
        )
        needsDisplay = true
    }

    // MARK: FramebufferResizeTarget

    func resizeColorTarget() {
        guard let surface, (try? surface.selectContext()) != nil else { return }
        do throws(RenderingError) {
            try renderer?.resizeTarget(pixelWidth: framebufferPixelSize.width, pixelHeight: framebufferPixelSize.height)
        } catch {
            lastError = error
            reportFailure(error)
        }
    }

    // MARK: GLWindowResourceOwner

    var windowResources: [any GLWindowResources] {
        renderer.map { [$0] } ?? []
    }
}
