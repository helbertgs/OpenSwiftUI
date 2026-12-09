//
// WindowRenderTargetTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
import Testing
@testable import OpenSwiftUI

/// The needs-display logic of `_HostingView`, with a fake window and a fake GL device.
@MainActor
@Suite("WindowRenderTarget")
struct WindowRenderTargetTests {

    @MainActor
    struct Rig {
        let host: _HostingView<EmptyView>
        let window = FakeHostingWindow()
        let device = FakeGLDevice()
        var wakeUps = Counter()
        var failures = Failures()

        @MainActor final class Counter { var count = 0 }
        @MainActor final class Failures { var errors: [RenderingError] = [] }

        init() {
            host = _HostingView(rootView: EmptyView(), frame: Rect3D(x: 0, y: 0, width: 32, height: 24))
            host.surfaceOverride = window
            let device = device
            host.rendererFactory = { () throws(RenderingError) -> GLRenderer in
                try GLRenderer(device: device, programDriver: FakeGLProgramDriver())
            }
            let wakeUps = wakeUps, failures = failures
            host.postEmptyEvent = { wakeUps.count += 1 }
            host.reportFailure = { failures.errors.append($0) }
            host.viewDidMoveToWindow()
        }
    }

    static func list() -> DisplayList {
        GraphicsContext.record(size: Size3D(width: 32, height: 24)) { $0.fill(Path(Rect3D(x: 2, y: 2, width: 10, height: 10)), with: .color(.red)) }
    }

    @Test func renderStoresTheListAndMarksTheViewWithoutDrawing() {
        let rig = Rig()
        rig.host.display()
        rig.host.needsDisplay = false
        let list = Self.list()

        rig.host.render(list)

        #expect(rig.host.displayList == list)
        #expect(rig.host.needsDisplay)
        #expect(rig.host.frameCount == 1)
        #expect(rig.window.swaps == 1)
    }

    @Test func invalidateMarksTheViewAndWakesTheLoopOnce() {
        let rig = Rig()
        rig.host.needsDisplay = false

        rig.host.invalidate()

        #expect(rig.host.needsDisplay)
        #expect(rig.wakeUps.count == 1)
    }

    @Test func aCleanViewDoesNotDraw() {
        let rig = Rig()
        rig.host.needsDisplay = false

        rig.host.display()

        #expect(rig.host.frameCount == 0)
        #expect(rig.window.swaps == 0)
        #expect(rig.window.selections == 0)
    }

    @Test func oneInvalidationDrawsOneFrame() {
        let rig = Rig()
        rig.host.render(Self.list())

        rig.host.display()
        rig.host.display()

        #expect(rig.host.frameCount == 1)
        #expect(rig.window.swaps == 1)
        #expect(rig.host.needsDisplay == false)
    }

    @Test func theFramebufferSizeAndScaleComeFromTheWindow() throws {
        let rig = Rig()
        #expect(rig.host.displayScale == 2)
        #expect(rig.host.framebufferPixelSize == (64, 48))

        rig.host.render(Self.list())
        rig.host.display()

        #expect(rig.device.calls.contains(.createRenderbuffer(width: 64, height: 48, samples: 4, format: .srgba8)))
    }

    @Test func aScaleChangeInvalidatesAndRedrawsAtTheNewScale() {
        let rig = Rig()
        rig.host.render(Self.list())
        rig.host.display()

        GLFWFramebufferResize.contentScaleChanged(x: 3, windowWidth: 32, on: rig.host)
        #expect(rig.host.displayScale == 3)
        #expect(rig.host.needsDisplay)
        #expect(rig.wakeUps.count == 1)
    }

    @Test func aFramebufferResizeResizesTheTargetAndRedraws() {
        let rig = Rig()
        rig.host.render(Self.list())
        rig.host.display()
        rig.device.clearCalls()

        GLFWFramebufferResize.framebufferSizeChanged(width: 100, height: 80, on: rig.host)

        #expect(rig.device.calls.contains(.viewport(width: 100, height: 80)))
        #expect(rig.host.renderer?.pixelSize.width == 100 && rig.host.renderer?.pixelSize.height == 80)
        #expect(rig.host.needsDisplay)
        rig.host.display()
        #expect(rig.host.frameCount == 2)
    }

    @Test func aMinimizedWindowKeepsItsTargetSize() {
        let rig = Rig()
        rig.host.render(Self.list())
        rig.host.display()

        GLFWFramebufferResize.framebufferSizeChanged(width: 0, height: 0, on: rig.host)

        #expect(rig.host.renderer?.pixelSize.width == 64 && rig.host.renderer?.pixelSize.height == 48)
    }

    @Test func aFailedContextSelectionReportsAndSkipsTheFrame() {
        let rig = Rig()
        rig.window.contextFails = true
        rig.host.render(Self.list())

        rig.host.display()

        #expect(rig.host.frameCount == 0)
        #expect(rig.window.swaps == 0)
        #expect(rig.host.lastError != nil)
        #expect(rig.failures.errors.count == 1)
    }

    @Test func aFailedFrameIsRetriedAfterTheNextInvalidation() {
        let rig = Rig()
        rig.window.contextFails = true
        rig.host.render(Self.list())
        rig.host.display()

        rig.window.contextFails = false
        rig.host.invalidate()
        rig.host.display()

        #expect(rig.host.frameCount == 1)
        #expect(rig.host.lastError == nil)
    }

    // MARK: Graph

    @Test func theGraphsChangeNotificationInvalidatesTheHost() {
        let rig = Rig()
        let graph = Graph()
        rig.host.connect(graph)
        rig.host.needsDisplay = false

        graph.onNeedsUpdate?()

        #expect(rig.host.needsDisplay)
        #expect(rig.wakeUps.count == 1)
    }

    @Test func theGraphDoesNotKeepTheHostAlive() {
        let graph = Graph()
        weak var weakHost: _HostingView<EmptyView>?
        do {
            let host = _HostingView(rootView: EmptyView(), frame: .zero)
            weakHost = host
            host.connect(graph)
        }
        #expect(weakHost == nil)
        graph.onNeedsUpdate?()
    }

    // MARK: Teardown

    @Test func theHostOffersItsRendererToTheWindowTeardown() {
        let rig = Rig()
        #expect(rig.host.windowResources.isEmpty)
        rig.host.render(Self.list())
        rig.host.display()
        #expect(rig.host.windowResources.count == 1)
    }
}
