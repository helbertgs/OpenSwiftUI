//
// RenderSurfaceTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI
import Testing

@MainActor
@Suite("RenderSurface")
struct RenderSurfaceTests {
    @Test func `the open GL renderer asks for A core context with stencil samples and SRGB`() {
        let requirements = Rendering.OpenGL.Renderer.requirements

        #expect(requirements.api == .openGL(major: 3, minor: 3))
        #expect(requirements.samples == 4)
        #expect(requirements.stencilBits == 8)
        #expect(requirements.sRGB)
    }

    @Test func `requirements reach the window request`() {
        var request = WindowRequest(samples: 0, stencilBits: 0, sRGB: false)

        request.apply(RenderRequirements(api: .software, samples: 2, stencilBits: 8, sRGB: true))

        #expect(request.samples == 2)
        #expect(request.stencilBits == 8)
        #expect(request.sRGB)
    }

    @Test func `the renderer makes the surface current before loading functions`() {
        let surface = FakeHostingWindow()
        var order: [String] = []
        let saved = Rendering.OpenGL.Renderer.loadFunctions
        defer { Rendering.OpenGL.Renderer.loadFunctions = saved }
        Rendering.OpenGL.Renderer.loadFunctions = { order.append("load"); return false }

        #expect(throws: RenderingError.glLoaderFailed) { _ = try DefaultRenderer.make(for: surface) }
        #expect(surface.selections == 1)
        #expect(order == ["load"])
    }

    @Test func `a surface that cannot be made current fails before anything is loaded`() {
        let surface = FakeHostingWindow()
        surface.contextFails = true
        let saved = Rendering.OpenGL.Renderer.loadFunctions
        defer { Rendering.OpenGL.Renderer.loadFunctions = saved }
        Rendering.OpenGL.Renderer.loadFunctions = { Issue.record("loaded without a context"); return true }

        #expect(throws: RenderingError.surfaceUnavailable("context")) { _ = try DefaultRenderer.make(for: surface) }
    }

    @Test func `a host reports A surface that cannot be made current`() {
        let surface = FakeHostingWindow()
        surface.contextFails = true
        let host = _HostingView(rootView: EmptyView(), frame: .init(x: 0, y: 0, width: 8, height: 8))
        host.surfaceOverride = surface
        host.reportFailure = { _ in }
        host.display()

        #expect(host.lastError == .surfaceUnavailable("context"))
        #expect(host.frameCount == 0)
    }

    @Test func `gl failures are backend failures not port cases`() {
        let error = RenderingError.shaderCompilation("boom")

        #expect(error == .backend(BackendFailure(backend: "OpenGL", kind: "shaderCompilation", message: "boom")))
        #expect(RenderingError.textureTooLarge(width: 3, height: 4) == .backend(BackendFailure(backend: "OpenGL", kind: "textureTooLarge", message: "3x4")))
    }
}
