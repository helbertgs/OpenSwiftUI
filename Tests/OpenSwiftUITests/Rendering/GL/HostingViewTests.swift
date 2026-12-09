//
// HostingViewTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
import Testing
@testable import OpenSwiftUI

/// Needs a display. Set `OPENSWIFTUI_RUN_GL_TESTS=1`.
@MainActor
@Suite("HostingView")
struct HostingViewTests {

    @Test(.enabled(if: GLTestContext.isEnabled, "Needs a display. Set OPENSWIFTUI_RUN_GL_TESTS=1."))
    func aHiddenWindowShowsWhatSoftwareDraws() throws {
        let problems = try GLChecks.hostingView()
        #expect(problems.isEmpty, "\(problems.joined(separator: "\n"))")
    }

    // MARK: - Driven by the view graph (fake window and fake GL device)

    /// A view that changes when `color` does.
    struct Tinted : View {
        var color: Color
        var body: some View { color }
    }

    @MainActor
    struct Rig {
        let host: _HostingView<Tinted>
        let window = FakeHostingWindow()
        let device = FakeGLDevice()
        let wakeUps = Counter()

        @MainActor final class Counter { var count = 0 }

        init(color: Color = .red) {
            host = _HostingView(rootView: Tinted(color: color), frame: Rect3D(x: 0, y: 0, width: 32, height: 24))
            host.surfaceOverride = window
            let device = device
            host.rendererFactory = { () throws(RenderingError) -> GLRenderer in
                try GLRenderer(device: device, programDriver: FakeGLProgramDriver())
            }
            let wakeUps = wakeUps
            host.postEmptyEvent = { wakeUps.count += 1 }
            host.viewDidMoveToWindow()
        }
    }

    @Test func theFirstFrameDrawsTheListOfTheGraph() {
        let rig = Rig()

        rig.host.display()

        #expect(rig.host.frameCount == 1)
        #expect(rig.host.displayList.colorFrames == [[0, 0, 32, 24]])
        #expect(!rig.device.drawCalls.isEmpty)
    }

    @Test func twoRendersWithNoChangeGiveOneBackendCall() {
        let rig = Rig()
        rig.host.display()
        rig.device.clearCalls()

        rig.host.invalidate()
        rig.host.display()
        rig.host.render(interval: 0.016, updateDisplayList: true, targetTimestamp: nil)

        #expect(rig.host.frameCount == 1)
        #expect(rig.window.swaps == 1)
        #expect(rig.device.calls.isEmpty, "an unchanged frame costs no GL work")
    }

    @Test func aChangeThroughTheGraphGivesASecondBackendCall() {
        let rig = Rig()
        rig.host.display()
        let before = rig.wakeUps.count

        rig.host.viewGraph.setRootView(Tinted(color: .blue))
        #expect(rig.host.needsDisplay)
        #expect(rig.wakeUps.count > before)
        rig.host.display()

        #expect(rig.host.frameCount == 2)
        #expect(rig.window.swaps == 2)
    }

    @Test func severalChangesBeforeTheLoopWakesGiveOneFrame() {
        let rig = Rig()
        rig.host.display()

        rig.host.viewGraph.setRootView(Tinted(color: .green))
        rig.host.viewGraph.setRootView(Tinted(color: .blue))
        rig.host.display()
        rig.host.display()

        #expect(rig.host.frameCount == 2)
    }

    @Test func aChangeThatDrawsTheSamePictureDoesNotDraw() {
        let rig = Rig()
        rig.host.display()

        rig.host.viewGraph.setRootView(Tinted(color: .red))
        rig.host.display()

        #expect(rig.host.frameCount == 1)
    }

    @Test func aNewSizeIsProposedToTheGraphAndDrawn() {
        let rig = Rig()
        rig.host.display()

        rig.host.frame = Rect3D(x: 0, y: 0, width: 50, height: 40)
        #expect(rig.host.needsDisplay)
        rig.host.display()

        #expect(rig.host.frameCount == 2)
        #expect(rig.host.displayList.colorFrames == [[0, 0, 50, 40]])
    }

    @Test func aNewScaleDrawsAgainAndReachesTheGraph() {
        let rig = Rig()
        rig.host.display()

        rig.host.displayScale = 3
        rig.host.display()

        #expect(rig.host.frameCount == 2)
        #expect(rig.host.viewGraph.data.environment.displayScale == 3)
    }

    @Test func aNewFramebufferSizeDrawsAgain() {
        let rig = Rig()
        rig.host.display()

        GLFWFramebufferResize.framebufferSizeChanged(width: 100, height: 80, on: rig.host)
        rig.host.display()

        #expect(rig.host.frameCount == 2)
    }

    @Test func aGivenListReplacesTheGraph() {
        let rig = Rig()
        let list = GraphicsContext.record(size: Size3D(width: 32, height: 24)) { $0.fill(Path(Rect3D(x: 2, y: 2, width: 4, height: 4)), with: .color(.blue)) }
        rig.host.render(list)

        rig.host.display()
        rig.host.viewGraph.setRootView(Tinted(color: .green))
        rig.host.display()

        #expect(rig.host.displayList == list)
        #expect(rig.host.frameCount == 2)
    }

    @Test func updateDisplayListFalseDrawsTheStoredList() {
        let rig = Rig()
        rig.host.display()
        rig.host.viewGraph.setRootView(Tinted(color: .blue))

        rig.host.render(interval: 0, updateDisplayList: false, targetTimestamp: nil)

        // The graph was not asked for a new list, and nothing else changed.
        #expect(rig.host.frameCount == 1)
        #expect(rig.host.displayList.colorFrames == [[0, 0, 32, 24]])
    }
}
