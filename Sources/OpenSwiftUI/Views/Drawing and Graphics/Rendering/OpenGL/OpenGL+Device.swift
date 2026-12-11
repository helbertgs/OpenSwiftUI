//
// OpenGL+Device.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@preconcurrency import OpenGLAD

extension Rendering.OpenGL {
  /// The OpenGL calls the renderer makes, behind a seam so tests can run without a context. Every id is an `Int`.
  ///
  /// Coordinates follow OpenGL: framebuffer rectangles have their origin at the bottom left.
  @MainActor
  protocol Device {

    // MARK: Capabilities

    /// `GL_MAX_TEXTURE_SIZE`.
    var maxTextureSize: Int { get }
    /// `GL_MAX_SAMPLES`.
    var maxSamples: Int { get }
    /// Reads and clears the error flags. Returns the first error, or `0`.
    func takeError() -> Int

    // MARK: Vertex streaming

    /// A vertex array and a dynamic buffer set up for interleaved `x, y, u, v` floats, or `nil` when allocation fails.
    func createVertexStream() -> (vertexArray: Int, vertexBuffer: Int)?
    func upload(vertices: [Float], vertexArray: Int, vertexBuffer: Int)
    /// Sets the blend state, makes the program and texture current, and draws triangles.
    func draw(vertexCount: Int, state: Rendering.OpenGL.BatchState)
    func deleteVertexStream(vertexArray: Int, vertexBuffer: Int)

    // MARK: Textures

    func createTexture() -> Int?
    func deleteTexture(_ texture: Int)
    func bind(texture: Int?, unit: Int)
    /// Allocates storage (`glTexImage2D`), with `bytes` when given.
    func allocate(
      texture: Int, width: Int, height: Int, format: Rendering.OpenGL.TextureFormat, swizzle: Rendering.OpenGL.TextureSwizzle,
      bytes: [UInt8]?)
    /// Replaces a rectangle (`glTexSubImage2D`).
    func update(
      texture: Int, x: Int, y: Int, width: Int, height: Int, format: Rendering.OpenGL.TextureFormat, bytes: [UInt8])
    func setSampling(texture: Int, filter: Rendering.OpenGL.TextureFilter, wrap: Rendering.OpenGL.TextureWrap)

    // MARK: Framebuffers

    func createRenderbuffer(width: Int, height: Int, samples: Int, format: Rendering.OpenGL.RenderbufferFormat)
      -> Int?
    func deleteRenderbuffer(_ renderbuffer: Int)
    func createFramebuffer() -> Int?
    func deleteFramebuffer(_ framebuffer: Int)
    func attach(framebuffer: Int, color: Rendering.OpenGL.ColorAttachment, depthStencil: Int?)
    /// `glCheckFramebufferStatus`. `36053` is `GL_FRAMEBUFFER_COMPLETE`.
    func status(of framebuffer: Int) -> Int
    /// Makes `framebuffer` the draw and read target. `0` is the window.
    func bind(framebuffer: Int)
    /// Copies a rectangle (`glBlitFramebuffer`). Rectangles are `(x, y, width, height)` from the bottom left.
    func blit(
      from source: Int, to destination: Int, sourceRect: Pixel.Region, destinationRect: Pixel.Region,
      includeStencil: Bool, linear: Bool)
    /// Reads RGBA8 bytes, bottom row first.
    func readPixels(framebuffer: Int, x: Int, y: Int, width: Int, height: Int) -> [UInt8]

    // MARK: State

    func setViewport(x: Int, y: Int, width: Int, height: Int)
    /// Clears color, and stencil to `stencil`, of the bound framebuffer. Scissor and masks are lifted for the clear.
    func clear(color: SIMD4<Double>, stencil: Int)
    /// A rectangle from the bottom left, or `nil` to switch the scissor test off.
    func setScissor(_ region: Pixel.Region?)
    /// A blend state, or `nil` to switch blending off.
    func setBlend(_ state: Rendering.OpenGL.BlendState?)
    func setStencil(_ state: Rendering.OpenGL.StencilState)
    func setColorWriteEnabled(_ enabled: Bool)
    /// `GL_FRAMEBUFFER_SRGB`.
    func setSRGBEncoding(_ enabled: Bool)
    /// `GL_MULTISAMPLE`: when off, every sample of a pixel is covered or not as one.
    func setMultisampling(_ enabled: Bool)
    /// Puts the global state in the renderer's baseline: no depth test, no culling, premultiplied alpha.
    func resetState()
  }
}
