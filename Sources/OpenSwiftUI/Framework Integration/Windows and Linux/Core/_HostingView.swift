//
// _HostingView.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import OpenSpatial

/// The window a ``_HostingView`` draws into.
@MainActor
protocol HostingWindow: RenderSurface {
    /// The framebuffer size in pixels.
    var framebufferSize: (width: Int, height: Int) { get }

    /// The window size in screen coordinates.
    var windowSize: (width: Int, height: Int) { get }

    /// The x value of the window's content scale, or `nil` when GLFW cannot tell.
    var contentScaleX: Double? { get }
}

/// The content view of a ``_Window``: it renders the `DisplayList` of its ``viewGraph`` with its ``SurfaceRenderer`` into the window.
///
/// The root transform of every frame is `scale(displayScale)`: the list is in points and the framebuffer in pixels.
/// ``render(_:)`` replaces the graph with one fixed list (the rendering demo, tests).
///
/// A frame is drawn only when something asked for it. ``invalidate()`` marks the view as needing display and wakes the event
/// loop with `glfwPostEmptyEvent()`. The loop then calls ``display()`` through ``_Window/displayIfNeeded()``, which asks the
/// graph for its list and draws it only when the list, the size or the scale changed since the last frame that was drawn.
@MainActor
final class _HostingView<Content: View>: WindowContent, ViewRendererHost, DeadlineHost,
    FramebufferResizeTarget, Rendering.OpenGL.WindowResourceOwner
{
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
    private struct DrawnFrame: Equatable {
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

    /// The window the view is in.
    weak var window: _Window?

    /// Whether the view needs a frame.
    var needsDisplay = true

    /// The window size, in screen coordinates. The graph is proposed this size in points (``pointSize``).
    var frame: Rect3D {
        didSet {
            guard frame.size != oldValue.size else { return }
            viewGraph.setProposedSize(pointSize)
            needsDisplay = true
        }
    }

    /// How many screen coordinates one point covers: the display scale where screen coordinates are pixels, 1 elsewhere.
    var screenCoordinatesPerPoint: Double = 1 {
        didSet {
            guard screenCoordinatesPerPoint != oldValue else { return }
            viewGraph.setProposedSize(pointSize)
            needsDisplay = true
        }
    }

    /// The size the graph lays out in, in points.
    var pointSize: Size3D {
        Size3D(
            width: frame.size.width / screenCoordinatesPerPoint,
            height: frame.size.height / screenCoordinatesPerPoint,
        )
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
    private(set) var renderer: any SurfaceRenderer?

    /// Makes the renderer for a surface: it makes the surface current and loads what the backend needs. Tests replace it with a fake.
    var rendererFactory: (any RenderSurface) throws(RenderingError) -> any SurfaceRenderer = {
        (surface: any RenderSurface) throws(RenderingError) -> any SurfaceRenderer in
        try DefaultRenderer.make(for: surface)
    }

    /// Wakes the event loop. `glfwPostEmptyEvent` by default; tests replace it.
    var postEmptyEvent: @MainActor () -> Void = {
        Windowing.GLFW.Platform.shared.system.postEmptyEvent()
    }

    /// Reports a failed frame. Standard error by default.
    var reportFailure: @MainActor (RenderingError) -> Void = { error in
        FileHandle.standardError.write(Data("OpenSwiftUI: rendering failed: \(error)\n".utf8))
    }

    /// The window to draw into when the view is not a window's content view (tests).
    var surfaceOverride: any HostingWindow?

    private var surface: any HostingWindow? {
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
        viewGraph = ViewGraph(rootView: rootView, environment: environment, size: frame.size)
        self.frame = frame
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
    func render(interval: Double, updateDisplayList: Bool, targetTimestamp _: Double?) {
        needsDisplay = false
        if usesViewGraph, updateDisplayList {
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
        DrawnFrame(
            version: graphVersion, pixelSize: [framebufferPixelSize.width, framebufferPixelSize.height],
            scale: displayScale,
        )
    }

    // MARK: Drawing

    /// Draws a frame when the view needs display.
    func display() {
        guard needsDisplay else { return }
        let now = clock()
        let interval = lastFrameClock.map { now - $0 } ?? 0
        lastFrameClock = now
        render(interval: interval, updateDisplayList: true, targetTimestamp: nil)
    }

    /// The monotonic clock, in seconds. Tests replace it.
    var clock: () -> Double = { ProcessInfo.processInfo.systemUptime }

    /// The clock when the last frame started.
    private var lastFrameClock: Double?

    /// Seconds until a rule of the graph (an animation) asks to run again: `0` when it is due, `nil` when nothing waits.
    var secondsUntilNextUpdate: Double? {
        var seconds = viewGraph.inputRouter.secondsUntilDeadline
        if let next = viewGraph.graph.nextUpdate {
            let elapsed = lastFrameClock.map { clock() - $0 } ?? 0
            let graphSeconds = max(next - (graphTime + elapsed), 0)
            seconds = min(seconds ?? graphSeconds, graphSeconds)
        }
        return seconds
    }

    /// Asks for a frame when a deadline of the graph is due. The loop is awake already: nothing is posted.
    func deadlineReached() {
        if viewGraph.inputRouter.secondsUntilDeadline == 0 { viewGraph.inputRouter.tick() }
        if secondsUntilNextUpdate == 0 { needsDisplay = true }
    }

    private func drawFrame() {
        guard !isRendering, let surface else { return }
        isRendering = true
        defer { isRendering = false }
        do throws(RenderingError) {
            try surface.makeCurrent()
            if framebufferPixelSize.width <= 0 || framebufferPixelSize.height <= 0 {
                framebufferPixelSize = surface.framebufferSize
            }
            if renderer == nil {
                renderer = try rendererFactory(surface)
            }
            try renderer!.render(
                displayList, pixelWidth: framebufferPixelSize.width,
                pixelHeight: framebufferPixelSize.height, scale: displayScale,
            )
            renderer!.present()
            surface.present()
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
    func viewDidMoveToWindow() {
        guard let surface else { return }
        framebufferPixelSize = surface.framebufferSize
        displayScale = WindowScale.displayScale(
            contentScaleX: surface.contentScaleX, framebufferWidth: surface.framebufferSize.width,
            windowWidth: surface.windowSize.width,
        )
        needsDisplay = true
    }

    // MARK: FramebufferResizeTarget

    func resizeColorTarget() {
        guard let surface, (try? surface.makeCurrent()) != nil else { return }
        do throws(RenderingError) {
            try renderer?.resizeTarget(
                pixelWidth: framebufferPixelSize.width, pixelHeight: framebufferPixelSize.height,
            )
        } catch {
            lastError = error
            reportFailure(error)
        }
    }

    // MARK: Rendering.OpenGL.WindowResourceOwner

    var windowResources: [any Rendering.OpenGL.WindowResources] {
        renderer.map { [$0] } ?? []
    }
}
