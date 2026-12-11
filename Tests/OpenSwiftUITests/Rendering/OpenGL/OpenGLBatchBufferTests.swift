//
// OpenGLBatchBufferTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI
import Testing

@MainActor
@Suite("Rendering.OpenGL.BatchBuffer")
struct OpenGLBatchBufferTests {
    private let first = Rendering.OpenGL.BatchState(program: 1, texture: nil, blend: .normal)
    private let second = Rendering.OpenGL.BatchState(program: 2, texture: 7, blend: nil)

    @Test func `groups vertices by consecutive state`() throws {
        let device = FakeGLDevice()
        let buffer = try Rendering.OpenGL.BatchBuffer(device: device)
        for _ in 0 ..< 3 { try buffer.append(vertices: [0, 0, 0, 0], state: first) }
        for _ in 0 ..< 2 { try buffer.append(vertices: [1, 1, 1, 1], state: second) }
        buffer.flush()
        #expect(device.calls.filter { $0 == .createVertexStream }.count == 1)
        #expect(device.drawCalls.map(\.vertexCount) == [3, 2])
        #expect(device.drawCalls.map(\.state) == [first, second])
        #expect(device.calls.filter { if case .upload = $0 { true } else { false } }.count == 2)
        #expect(buffer.drawCallCount == 2)
    }

    @Test func `deinit deletes the vertex stream`() throws {
        let device = FakeGLDevice()
        var buffer: Rendering.OpenGL.BatchBuffer? = try Rendering.OpenGL.BatchBuffer(device: device)
        #expect(buffer != nil)
        buffer = nil
        #expect(device.calls.contains(.deleteVertexStream(vertexArray: 11, vertexBuffer: 12)))
    }

    @Test func `rejects incomplete vertices`() throws {
        let device = FakeGLDevice()
        let buffer = try Rendering.OpenGL.BatchBuffer(device: device)
        #expect(throws: Rendering.OpenGL.BatchBuffer.Error.invalidVertexData) { try buffer.append(vertices: [0, 1, 2], state: first) }
        buffer.flush()
        #expect(device.drawCalls.isEmpty)
    }

    @Test func `discard drops pending vertices`() throws {
        let device = FakeGLDevice()
        let buffer = try Rendering.OpenGL.BatchBuffer(device: device)
        try buffer.append(vertices: [0, 0, 0, 0], state: first)
        buffer.discardPendingVertices()
        buffer.flush()
        #expect(device.drawCalls.isEmpty)
    }

    @Test func `failed allocation throws`() {
        let device = FakeGLDevice()
        device.failsVertexStream = true
        #expect(throws: Rendering.OpenGL.BatchBuffer.Error.bufferCreationFailed) { _ = try Rendering.OpenGL.BatchBuffer(device: device) }
    }
}
