//
// OpenGLBlendModeTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI
import Testing

@MainActor
@Suite("Rendering.OpenGL.BlendMode")
struct OpenGLBlendModeTests {
    static let fixedFunction: Set<Int> = [0, 8, 2, 6, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27]

    @Test(arguments: 0 ..< 28)
    func `classifies every mode`(raw: Int) {
        let mapping = Rendering.OpenGL.BlendMode.mapping(for: GraphicsContext.BlendMode(rawValue: raw))
        if Self.fixedFunction.contains(raw) {
            guard case .state = mapping else { Issue.record("mode \(raw) should map to GL state"); return }
        } else {
            #expect(mapping == .requiresBlendProgram)
        }
    }

    @Test func `normal is premultiplied source over`() {
        #expect(Rendering.OpenGL.BlendMode.mapping(for: .normal) == .state(.normal))
        #expect(Rendering.OpenGL.BlendState.normal.sourceRGB == .one && Rendering.OpenGL.BlendState.normal.destinationRGB == .oneMinusSourceAlpha)
    }

    @Test func `plus lighter adds and clear zeroes`() {
        #expect(Rendering.OpenGL.BlendMode.mapping(for: .plusLighter) == .state(Rendering.OpenGL.BlendState(sourceRGB: .one, destinationRGB: .one, sourceAlpha: .one, destinationAlpha: .one)))
        #expect(Rendering.OpenGL.BlendMode.mapping(for: .clear) == .state(Rendering.OpenGL.BlendState(sourceRGB: .zero, destinationRGB: .zero, sourceAlpha: .zero, destinationAlpha: .zero)))
        #expect(Rendering.OpenGL.BlendMode.mapping(for: .copy) == .state(Rendering.OpenGL.BlendState(sourceRGB: .one, destinationRGB: .zero, sourceAlpha: .one, destinationAlpha: .zero)))
    }

    @Test func `multiply and screen use color factors`() {
        #expect(Rendering.OpenGL.BlendMode.mapping(for: .multiply) == .state(Rendering.OpenGL.BlendState(sourceRGB: .destinationColor, destinationRGB: .oneMinusSourceAlpha, sourceAlpha: .one, destinationAlpha: .oneMinusSourceAlpha)))
        #expect(Rendering.OpenGL.BlendMode.mapping(for: .screen) == .state(Rendering.OpenGL.BlendState(sourceRGB: .one, destinationRGB: .oneMinusSourceColor, sourceAlpha: .one, destinationAlpha: .oneMinusSourceAlpha)))
    }

    @Test func `porter duff factors`() {
        #expect(Rendering.OpenGL.BlendMode.mapping(for: .sourceIn) == .state(Rendering.OpenGL.BlendState(sourceRGB: .destinationAlpha, destinationRGB: .zero, sourceAlpha: .destinationAlpha, destinationAlpha: .zero)))
        #expect(Rendering.OpenGL.BlendMode.mapping(for: .xor) == .state(Rendering.OpenGL.BlendState(sourceRGB: .oneMinusDestinationAlpha, destinationRGB: .oneMinusSourceAlpha, sourceAlpha: .oneMinusDestinationAlpha, destinationAlpha: .oneMinusSourceAlpha)))
    }

    @Test func `batch draws carry the blend state`() throws {
        let device = FakeGLDevice()
        let buffer = try Rendering.OpenGL.BatchBuffer(device: device)
        guard case let .state(state) = Rendering.OpenGL.BlendMode.mapping(for: .plusLighter) else { Issue.record("no state"); return }
        try buffer.append(vertices: [0, 0, 0, 0], state: Rendering.OpenGL.BatchState(program: 3, texture: nil, blend: state))
        buffer.flush()
        #expect(device.drawCalls.first?.state.blend == state)
    }
}
