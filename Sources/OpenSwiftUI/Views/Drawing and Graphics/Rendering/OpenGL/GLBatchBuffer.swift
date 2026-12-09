//
// GLBatchBuffer.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

/// The GL state that must stay the same inside one vertex batch.
struct GLBatchState : Equatable, Hashable, Sendable {
    /// The linked program id.
    let program: Int
    /// The texture bound to unit 0, if any.
    let texture: Int?
    /// The blend state, or `nil` for no blending.
    let blend: GLBlendState?
}

/// Collects vertices that share a ``GLBatchState`` and streams them through one reusable vertex array and buffer.
///
/// A vertex is four floats: `x, y, u, v`. Positions are device pixels. Vertex data stays `Float` because it is the GPU's own format.
@MainActor
final class GLBatchBuffer {

    /// What can go wrong.
    enum Error : Swift.Error, Equatable, Sendable {
        /// The driver could not allocate a vertex array and buffer.
        case bufferCreationFailed
        /// The values are not a whole number of `x, y, u, v` vertices.
        case invalidVertexData
    }

    private let device: any GLDevice
    private let vertexArray: Int
    private let vertexBuffer: Int
    private var isReleased = false
    private var vertices: [Float] = []
    private var state: GLBatchState?

    /// The number of draw calls so far.
    private(set) var drawCallCount = 0

    /// Allocates the reusable vertex array and buffer.
    init(device: any GLDevice) throws(Error) {
        guard let stream = device.createVertexStream() else { throw .bufferCreationFailed }
        self.device = device
        vertexArray = stream.vertexArray
        vertexBuffer = stream.vertexBuffer
    }

    isolated deinit {
        release()
    }

    /// Deletes the vertex array and buffer. Safe to call twice. A released buffer draws nothing.
    func release() {
        guard !isReleased else { return }
        isReleased = true
        vertices.removeAll()
        state = nil
        device.deleteVertexStream(vertexArray: vertexArray, vertexBuffer: vertexBuffer)
    }

    /// Adds vertices to the pending batch. A different `state` than the pending one draws what is pending first.
    func append(vertices newVertices: [Float], state newState: GLBatchState) throws(Error) {
        guard newVertices.count.isMultiple(of: 4) else { throw .invalidVertexData }
        guard !newVertices.isEmpty, !isReleased else { return }
        if let state, state != newState { flush() }
        state = newState
        vertices.append(contentsOf: newVertices)
    }

    /// Drops what is pending without drawing it.
    func discardPendingVertices() {
        vertices.removeAll(keepingCapacity: true)
        state = nil
    }

    /// Uploads and draws what is pending.
    func flush() {
        guard let state, !vertices.isEmpty, !isReleased else { return }
        device.upload(vertices: vertices, vertexArray: vertexArray, vertexBuffer: vertexBuffer)
        device.draw(vertexCount: vertices.count / 4, state: state)
        drawCallCount += 1
        vertices.removeAll(keepingCapacity: true)
        self.state = nil
    }
}
