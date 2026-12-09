//
// GLBlendModeTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Testing
@testable import OpenSwiftUI

@MainActor
@Suite("GLBlendMode")
struct GLBlendModeTests {

    static let fixedFunction: Set<Int> = [0, 8, 2, 6, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27]

    @Test(arguments: 0..<28)
    func classifiesEveryMode(raw: Int) {
        let mapping = GLBlendMode.mapping(for: GraphicsContext.BlendMode(rawValue: raw))
        if Self.fixedFunction.contains(raw) {
            guard case .state = mapping else { Issue.record("mode \(raw) should map to GL state"); return }
        } else {
            #expect(mapping == .requiresBlendProgram)
        }
    }

    @Test func normalIsPremultipliedSourceOver() {
        #expect(GLBlendMode.mapping(for: .normal) == .state(.normal))
        #expect(GLBlendState.normal.sourceRGB == .one && GLBlendState.normal.destinationRGB == .oneMinusSourceAlpha)
    }

    @Test func plusLighterAddsAndClearZeroes() {
        #expect(GLBlendMode.mapping(for: .plusLighter) == .state(GLBlendState(sourceRGB: .one, destinationRGB: .one, sourceAlpha: .one, destinationAlpha: .one)))
        #expect(GLBlendMode.mapping(for: .clear) == .state(GLBlendState(sourceRGB: .zero, destinationRGB: .zero, sourceAlpha: .zero, destinationAlpha: .zero)))
        #expect(GLBlendMode.mapping(for: .copy) == .state(GLBlendState(sourceRGB: .one, destinationRGB: .zero, sourceAlpha: .one, destinationAlpha: .zero)))
    }

    @Test func multiplyAndScreenUseColorFactors() {
        #expect(GLBlendMode.mapping(for: .multiply) == .state(GLBlendState(sourceRGB: .destinationColor, destinationRGB: .oneMinusSourceAlpha, sourceAlpha: .one, destinationAlpha: .oneMinusSourceAlpha)))
        #expect(GLBlendMode.mapping(for: .screen) == .state(GLBlendState(sourceRGB: .one, destinationRGB: .oneMinusSourceColor, sourceAlpha: .one, destinationAlpha: .oneMinusSourceAlpha)))
    }

    @Test func porterDuffFactors() {
        #expect(GLBlendMode.mapping(for: .sourceIn) == .state(GLBlendState(sourceRGB: .destinationAlpha, destinationRGB: .zero, sourceAlpha: .destinationAlpha, destinationAlpha: .zero)))
        #expect(GLBlendMode.mapping(for: .xor) == .state(GLBlendState(sourceRGB: .oneMinusDestinationAlpha, destinationRGB: .oneMinusSourceAlpha, sourceAlpha: .oneMinusDestinationAlpha, destinationAlpha: .oneMinusSourceAlpha)))
    }

    @Test func batchDrawsCarryTheBlendState() throws {
        let device = FakeGLDevice()
        let buffer = try GLBatchBuffer(device: device)
        guard case .state(let state) = GLBlendMode.mapping(for: .plusLighter) else { Issue.record("no state"); return }
        try buffer.append(vertices: [0, 0, 0, 0], state: GLBatchState(program: 3, texture: nil, blend: state))
        buffer.flush()
        #expect(device.drawCalls.first?.state.blend == state)
    }
}
