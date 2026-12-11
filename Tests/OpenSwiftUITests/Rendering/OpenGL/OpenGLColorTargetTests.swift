//
// OpenGLColorTargetTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI
import Testing

@MainActor
@Suite("Rendering.OpenGL.ColorTarget")
struct OpenGLColorTargetTests {
    @Test func `multisampled target has SRGB color and depth stencil`() throws {
        let device = FakeGLDevice()
        let target = try Rendering.OpenGL.ColorTarget(device: device, width: 16, height: 8, samples: 4)
        #expect(device.calls.contains(.createRenderbuffer(width: 16, height: 8, samples: 4, format: .srgba8)))
        #expect(device.calls.contains(.createRenderbuffer(width: 16, height: 8, samples: 4, format: .depth24Stencil8)))
        #expect(target.samples == 4)
        #expect(target.resolvedFramebuffer != target.framebuffer)
    }

    @Test func `single sample target still resolves into A texture`() throws {
        let device = FakeGLDevice()
        let target = try Rendering.OpenGL.ColorTarget(device: device, width: 4, height: 4, samples: 0)
        #expect(device.calls.contains(.createRenderbuffer(width: 4, height: 4, samples: 0, format: .srgba8)))
        #expect(device.calls.contains { if case .allocate(_, 4, 4, .srgba8, _, false) = $0 { true } else { false } })
        #expect(target.resolvedTexture != nil)
    }

    @Test func `samples are capped at the device limit`() throws {
        let device = FakeGLDevice()
        device.maxSamples = 2
        #expect(try Rendering.OpenGL.ColorTarget(device: device, width: 4, height: 4, samples: 8).samples == 2)
    }

    @Test func `resize recreates only when the size changes`() throws {
        let device = FakeGLDevice()
        let target = try Rendering.OpenGL.ColorTarget(device: device, width: 8, height: 8, samples: 4)
        try target.resize(width: 8, height: 8)
        #expect(target.creationCount == 1)
        try target.resize(width: 16, height: 8)
        #expect(target.creationCount == 2)
        #expect(target.width == 16)
        #expect(device.calls.contains { if case .deleteFramebuffer = $0 { true } else { false } })
    }

    @Test func `incomplete framebuffer throws its status`() {
        let device = FakeGLDevice()
        device.framebufferStatus = 36054
        #expect(throws: RenderingError.framebufferIncomplete(36054)) { _ = try Rendering.OpenGL.ColorTarget(device: device, width: 4, height: 4, samples: 0) }
    }

    @Test func `resolve blits to the window or the texture`() throws {
        let device = FakeGLDevice()
        let target = try Rendering.OpenGL.ColorTarget(device: device, width: 8, height: 4, samples: 4)
        device.clearCalls()
        target.resolve(to: .window)
        let full = Pixel.Region(minX: 0, minY: 0, maxX: 8, maxY: 4)
        #expect(device.calls.contains(.blit(from: target.framebuffer, to: 0, source: full, destination: full)))
        // The window's framebuffer stays bound: swapping buffers with an off-screen framebuffer bound shows nothing on macOS.
        #expect(device.calls.last == .bindFramebuffer(0))
        target.resolve(to: .texture)
        #expect(device.calls.contains(.blit(from: target.framebuffer, to: target.resolvedFramebuffer, source: full, destination: full)))
    }

    @Test func `oversized target throws`() {
        let device = FakeGLDevice()
        device.maxTextureSize = 8
        #expect(throws: RenderingError.surfaceTooLarge(width: 16, height: 4)) { _ = try Rendering.OpenGL.ColorTarget(device: device, width: 16, height: 4, samples: 0) }
    }

    @Test func `deinit deletes the objects`() throws {
        let device = FakeGLDevice()
        var target: Rendering.OpenGL.ColorTarget? = try Rendering.OpenGL.ColorTarget(device: device, width: 4, height: 4, samples: 4)
        #expect(target != nil)
        target = nil
        #expect(device.calls.filter { if case .deleteFramebuffer = $0 { true } else { false } }.count == 2)
        #expect(device.calls.filter { if case .deleteRenderbuffer = $0 { true } else { false } }.count == 2)
    }
}

/// A real 16×16 target, cleared to red, resized, resolved and read back.
@MainActor
@Suite("GLColorTargetGPU", .enabled(if: OpenGLTestContext.isEnabled))
struct OpenGLColorTargetGPUTests {
    @Test func `create resize and resolve reads back red`() throws {
        let problems = try OpenGLChecks.colorTarget()
        #expect(problems.isEmpty, "\(problems)")
    }
}
