//
// GLFWResourceTeardownTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
import Testing
@testable import OpenSwiftUI

@MainActor
@Suite("GLFWResourceTeardown")
struct GLFWResourceTeardownTests {
    typealias Fake = FakeGLFWContextDriver

    @Test func deletesShadersThenTexturesThenFBOsThenBatches() {
        let driver = Fake(current: Fake.a)
        let resources = RecordingWindowResources(driver: driver)

        GLFWWindowTeardown(driver: driver).destroy(Fake.a, resources: [resources])

        #expect(driver.log == ["shaders", "textures", "fbos", "batches", "destroyWindow"])
    }

    @Test func eachStageRunsForEveryRendererBeforeTheNextStage() {
        let driver = Fake(current: Fake.a)
        let first = RecordingWindowResources(driver: driver)
        let second = RecordingWindowResources(driver: driver)

        GLFWWindowTeardown(driver: driver).destroy(Fake.a, resources: [first, second])

        #expect(driver.log == ["shaders", "shaders", "textures", "textures", "fbos", "fbos", "batches", "batches", "destroyWindow"])
    }

    @Test func aRendererReleasesEveryGLObjectItMade() throws {
        let fake = try FakeGLRenderer()
        try fake.render(GoldenScenes.record { context in
            context.fill(Path(Rect3D(x: 1, y: 1, width: 6, height: 6)), with: .color(.red))
            context.draw(Image(graphicsImage: GoldenScenes.testImage()), in: Rect3D(x: 0, y: 0, width: 8, height: 8))
        }, size: 8)
        fake.device.clearCalls()

        fake.renderer.invalidateShaders()
        #expect(fake.programs.deletedPrograms.isEmpty == false)
        fake.renderer.deleteTextures()
        let afterTextures = fake.device.calls
        fake.renderer.deleteFramebuffers()
        fake.renderer.deleteBatches()
        let calls = fake.device.calls

        #expect(afterTextures.contains { if case .deleteTexture = $0 { true } else { false } })
        let firstFramebuffer = calls.firstIndex { if case .deleteFramebuffer = $0 { true } else { false } }
        let streamDeletion = calls.firstIndex { if case .deleteVertexStream = $0 { true } else { false } }
        #expect(firstFramebuffer != nil && streamDeletion != nil)
        #expect(firstFramebuffer! < streamDeletion!)
        #expect(fake.renderer.root == nil)
    }

    @Test func releasingBatchesTwiceDeletesOnce() throws {
        let fake = try FakeGLRenderer()
        fake.device.clearCalls()

        fake.renderer.deleteBatches()
        fake.renderer.deleteBatches()

        let deletions = fake.device.calls.filter { if case .deleteVertexStream = $0 { true } else { false } }
        #expect(deletions.count == 1)
    }

    @Test func aTornDownRendererDoesNotDeleteAgainWhenItIsReleased() throws {
        let device = FakeGLDevice()
        var renderer: GLRenderer? = try GLRenderer(device: device, programDriver: FakeGLProgramDriver())
        renderer!.deleteBatches()
        device.clearCalls()

        renderer = nil

        #expect(device.calls.isEmpty)
    }
}
