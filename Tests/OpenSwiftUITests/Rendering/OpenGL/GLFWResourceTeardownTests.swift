//
// GLFWResourceTeardownTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@MainActor
@Suite("GLFWResourceTeardown")
struct GLFWResourceTeardownTests {
    private func make(current: WindowHandle?) -> (FakeWindowSystem, Windowing.GLFW.Platform) {
        let system = FakeWindowSystem()
        system.adopt(.a, current: current == .a)
        system.adopt(.b, current: current == .b)
        return (system, Windowing.GLFW.Platform(system: system))
    }

    @Test func `deletes shaders then textures then FB os then batches`() {
        let (system, platform) = make(current: .a)
        let resources = RecordingWindowResources(system: system)

        platform.destroy(.a, resources: [resources])

        #expect(system.log == ["shaders", "textures", "fbos", "batches", "destroyWindow"])
    }

    @Test func `each stage runs for every renderer before the next stage`() {
        let (system, platform) = make(current: .a)
        let first = RecordingWindowResources(system: system)
        let second = RecordingWindowResources(system: system)

        platform.destroy(.a, resources: [first, second])

        #expect(system.log == ["shaders", "shaders", "textures", "textures", "fbos", "fbos", "batches", "batches", "destroyWindow"])
    }

    @Test func `a renderer releases every GL object it made`() throws {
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
        #expect(try #require(firstFramebuffer) < #require(streamDeletion))
        #expect(fake.renderer.root == nil)
    }

    @Test func `releasing batches twice deletes once`() throws {
        let fake = try FakeGLRenderer()
        fake.device.clearCalls()

        fake.renderer.deleteBatches()
        fake.renderer.deleteBatches()

        let deletions = fake.device.calls.filter { if case .deleteVertexStream = $0 { true } else { false } }
        #expect(deletions.count == 1)
    }

    @Test func `a torn down renderer does not delete again when it is released`() throws {
        let device = FakeGLDevice()
        var renderer: Rendering.OpenGL.Renderer? = try Rendering.OpenGL.Renderer(device: device, programDriver: FakeGLProgramDriver())
        renderer?.deleteBatches()
        device.clearCalls()

        renderer = nil

        #expect(device.calls.isEmpty)
    }
}
