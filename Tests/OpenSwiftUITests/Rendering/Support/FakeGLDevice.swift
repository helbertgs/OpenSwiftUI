//
// FakeGLDevice.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI

/// A `GLDevice` that records every call and hands out sequential ids, so the GL backend runs without a context.
@MainActor
final class FakeGLDevice : GLDevice {

    enum Call : Equatable {
        case createVertexStream
        case upload(floatCount: Int)
        case draw(vertexCount: Int, state: GLBatchState)
        case deleteVertexStream(vertexArray: Int, vertexBuffer: Int)
        case createTexture(Int)
        case deleteTexture(Int)
        case allocate(texture: Int, width: Int, height: Int, format: GLTextureFormat, swizzle: GLTextureSwizzle, hasBytes: Bool)
        case update(texture: Int, x: Int, y: Int, width: Int, height: Int, format: GLTextureFormat)
        case setSampling(texture: Int, filter: GLTextureFilter, wrap: GLTextureWrap)
        case createRenderbuffer(width: Int, height: Int, samples: Int, format: GLRenderbufferFormat)
        case deleteRenderbuffer(Int)
        case createFramebuffer(Int)
        case deleteFramebuffer(Int)
        case attach(framebuffer: Int, color: GLColorAttachment, depthStencil: Int?)
        case bindFramebuffer(Int)
        case blit(from: Int, to: Int, source: Pixel.Region, destination: Pixel.Region)
        case readPixels(framebuffer: Int, width: Int, height: Int)
        case viewport(width: Int, height: Int)
        case clear(stencil: Int)
        case scissor(Pixel.Region?)
        case blend(GLBlendState?)
        case stencil(GLStencilState)
        case colorWrite(Bool)
        case srgb(Bool)
        case multisampling(Bool)
        case resetState
    }

    private(set) var calls: [Call] = []
    var maxTextureSize = 4096
    var maxSamples = 4
    var failsVertexStream = false
    var framebufferStatus = GLColorTarget.complete
    /// Errors that `takeError()` returns, one per call.
    var queuedErrors: [Int] = []
    private var next = 10
    /// Bytes `readPixels` returns, or zeros.
    var pixelsToRead: [UInt8]?

    func clearCalls() { calls.removeAll() }

    private func newID() -> Int { next += 1; return next }

    var drawCalls: [(vertexCount: Int, state: GLBatchState)] {
        calls.compactMap { if case .draw(let n, let s) = $0 { (n, s) } else { nil } }
    }

    var stencilStates: [GLStencilState] {
        calls.compactMap { if case .stencil(let s) = $0 { s } else { nil } }
    }

    func takeError() -> Int { queuedErrors.isEmpty ? 0 : queuedErrors.removeFirst() }

    func createVertexStream() -> (vertexArray: Int, vertexBuffer: Int)? {
        calls.append(.createVertexStream)
        return failsVertexStream ? nil : (11, 12)
    }
    func upload(vertices: [Float], vertexArray: Int, vertexBuffer: Int) { calls.append(.upload(floatCount: vertices.count)) }
    func draw(vertexCount: Int, state: GLBatchState) { calls.append(.draw(vertexCount: vertexCount, state: state)) }
    func deleteVertexStream(vertexArray: Int, vertexBuffer: Int) { calls.append(.deleteVertexStream(vertexArray: vertexArray, vertexBuffer: vertexBuffer)) }

    func createTexture() -> Int? { let id = newID(); calls.append(.createTexture(id)); return id }
    func deleteTexture(_ texture: Int) { calls.append(.deleteTexture(texture)) }
    func bind(texture: Int?, unit: Int) {}
    func allocate(texture: Int, width: Int, height: Int, format: GLTextureFormat, swizzle: GLTextureSwizzle, bytes: [UInt8]?) {
        calls.append(.allocate(texture: texture, width: width, height: height, format: format, swizzle: swizzle, hasBytes: bytes != nil))
    }
    func update(texture: Int, x: Int, y: Int, width: Int, height: Int, format: GLTextureFormat, bytes: [UInt8]) {
        calls.append(.update(texture: texture, x: x, y: y, width: width, height: height, format: format))
    }
    func setSampling(texture: Int, filter: GLTextureFilter, wrap: GLTextureWrap) {
        calls.append(.setSampling(texture: texture, filter: filter, wrap: wrap))
    }

    func createRenderbuffer(width: Int, height: Int, samples: Int, format: GLRenderbufferFormat) -> Int? {
        calls.append(.createRenderbuffer(width: width, height: height, samples: samples, format: format))
        return newID()
    }
    func deleteRenderbuffer(_ renderbuffer: Int) { calls.append(.deleteRenderbuffer(renderbuffer)) }
    func createFramebuffer() -> Int? { let id = newID(); calls.append(.createFramebuffer(id)); return id }
    func deleteFramebuffer(_ framebuffer: Int) { calls.append(.deleteFramebuffer(framebuffer)) }
    func attach(framebuffer: Int, color: GLColorAttachment, depthStencil: Int?) {
        calls.append(.attach(framebuffer: framebuffer, color: color, depthStencil: depthStencil))
    }
    func status(of framebuffer: Int) -> Int { framebufferStatus }
    func bind(framebuffer: Int) { calls.append(.bindFramebuffer(framebuffer)) }
    func blit(from source: Int, to destination: Int, sourceRect: Pixel.Region, destinationRect: Pixel.Region, includeStencil: Bool, linear: Bool) {
        calls.append(.blit(from: source, to: destination, source: sourceRect, destination: destinationRect))
    }
    func readPixels(framebuffer: Int, x: Int, y: Int, width: Int, height: Int) -> [UInt8] {
        calls.append(.readPixels(framebuffer: framebuffer, width: width, height: height))
        return pixelsToRead ?? [UInt8](repeating: 0, count: width * height * 4)
    }

    func setViewport(x: Int, y: Int, width: Int, height: Int) { calls.append(.viewport(width: width, height: height)) }
    func clear(color: SIMD4<Double>, stencil: Int) { calls.append(.clear(stencil: stencil)) }
    func setScissor(_ region: Pixel.Region?) { calls.append(.scissor(region)) }
    func setBlend(_ state: GLBlendState?) { calls.append(.blend(state)) }
    func setStencil(_ state: GLStencilState) { calls.append(.stencil(state)) }
    func setColorWriteEnabled(_ enabled: Bool) { calls.append(.colorWrite(enabled)) }
    func setSRGBEncoding(_ enabled: Bool) { calls.append(.srgb(enabled)) }
    func setMultisampling(_ enabled: Bool) { calls.append(.multisampling(enabled)) }
    func resetState() { calls.append(.resetState) }
}
