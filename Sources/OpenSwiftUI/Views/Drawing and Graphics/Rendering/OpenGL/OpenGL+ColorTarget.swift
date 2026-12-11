//
// OpenGL+ColorTarget.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

extension Rendering.OpenGL {
  /// An off-screen sRGB color target with a stencil buffer, optionally multisampled.
  ///
  /// The framebuffer has a `GL_SRGB8_ALPHA8` color renderbuffer (multisampled when `samples > 0`) and a `GL_DEPTH24_STENCIL8`
  /// renderbuffer. Drawing with `GL_FRAMEBUFFER_SRGB` on means shaders write linear values and the hardware stores the sRGB
  /// encoding, and blends in linear space like the software backend. ``resolve(to:)`` copies into a second, single-sample
  /// framebuffer whose color attachment is a texture, so shaders and `readPixels` can read what was drawn.
  @MainActor
  final class ColorTarget {

    /// Where ``resolve(to:)`` puts the pixels.
    enum Destination: Equatable {
      /// The window's framebuffer, at the target's size.
      case window
      /// The target's own single-sample texture, which shaders and `readPixels` read.
      case texture
    }

    private let device: any Rendering.OpenGL.Device
    private(set) var width = 0
    private(set) var height = 0
    private(set) var samples = 0

    /// The framebuffer that drawing goes to.
    private(set) var framebuffer = 0
    private var colorRenderbuffer: Int?
    private var depthStencil = 0
    private var resolveFramebuffer: Int?
    private var texture: Rendering.OpenGL.Texture?

    /// The single-sample framebuffer that holds the pixels after ``resolve(to:)`` with `.texture`.
    var resolvedFramebuffer: Int { resolveFramebuffer ?? 0 }

    /// The texture with the resolved pixels, valid after `resolve(to: .texture)`.
    var resolvedTexture: Rendering.OpenGL.Texture? { texture }

    /// How many times the GL objects were created.
    private(set) var creationCount = 0

    /// Creates a target of `width × height` with `samples` samples (`0` for none).
    ///
    /// - Throws: `framebufferIncomplete(status)`.
    init(device: any Rendering.OpenGL.Device, width: Int, height: Int, samples: Int) throws(RenderingError) {
      self.device = device
      try create(width: width, height: height, samples: min(samples, max(device.maxSamples, 0)))
    }

    isolated deinit {
      destroy()
    }

    /// Deletes the GL objects now. The target is empty afterwards and must not be drawn into.
    func release() {
      destroy()
    }

    /// Recreates the objects when `width` or `height` changed. A target of the same size is left alone.
    func resize(width newWidth: Int, height newHeight: Int) throws(RenderingError) {
      guard newWidth != width || newHeight != height else { return }
      destroy()
      try create(width: newWidth, height: newHeight, samples: samples)
    }

    /// Makes the target current for drawing, with the viewport covering it.
    func bind() {
      device.bind(framebuffer: framebuffer)
      device.setViewport(x: 0, y: 0, width: width, height: height)
    }

    /// Clears color to transparent and stencil to zero.
    func clear() {
      bind()
      device.clear(color: .zero, stencil: 0)
    }

    /// Copies the drawn pixels to `destination`, resolving samples with `glBlitFramebuffer`.
    ///
    /// - Parameter region: The part to copy, from the bottom left. `nil` copies everything.
    func resolve(to destination: Destination, region: Pixel.Region? = nil) {
      let area = region ?? Pixel.Region(minX: 0, minY: 0, maxX: width, maxY: height)
      switch destination {
      case .window:
        device.blit(
          from: framebuffer, to: 0, sourceRect: area, destinationRect: area, includeStencil: false,
          linear: false)
      case .texture:
        guard let resolveFramebuffer else { return }
        device.blit(
          from: framebuffer, to: resolveFramebuffer, sourceRect: area, destinationRect: area,
          includeStencil: false, linear: false)
      }
      // After a copy to the window the window's own framebuffer stays bound: swapping buffers while an off-screen framebuffer
      // is bound shows nothing on macOS.
      device.bind(framebuffer: destination == .window ? 0 : framebuffer)
    }

    /// The resolved pixels as RGBA8 bytes, bottom row first. Call `resolve(to: .texture)` first.
    func readPixels() -> [UInt8] {
      device.readPixels(framebuffer: resolvedFramebuffer, x: 0, y: 0, width: width, height: height)
    }

    // MARK: Objects

    private func create(width: Int, height: Int, samples: Int) throws(RenderingError) {
      self.width = width
      self.height = height
      self.samples = samples
      creationCount += 1
      guard width > 0, height > 0, width <= device.maxTextureSize, height <= device.maxTextureSize
      else {
        throw .surfaceTooLarge(width: width, height: height)
      }
      guard
        let stencilBuffer = device.createRenderbuffer(
          width: width, height: height, samples: samples, format: .depth24Stencil8)
      else {
        throw .framebufferIncomplete(0)
      }
      depthStencil = stencilBuffer
      guard
        let color = device.createRenderbuffer(
          width: width, height: height, samples: samples, format: .srgba8),
        let main = device.createFramebuffer(),
        let resolved = device.createFramebuffer()
      else {
        throw .framebufferIncomplete(0)
      }
      colorRenderbuffer = color
      framebuffer = main
      resolveFramebuffer = resolved
      let sampled = try Rendering.OpenGL.Texture(
        device: device, width: width, height: height, format: .srgba8, bytes: nil)
      texture = sampled
      sampled.setSampling(filter: .nearest)
      device.attach(framebuffer: main, color: .renderbuffer(color), depthStencil: stencilBuffer)
      device.attach(framebuffer: resolved, color: .texture(sampled.identifier), depthStencil: nil)
      let resolvedStatus = device.status(of: resolved)
      guard resolvedStatus == Self.complete else { throw .framebufferIncomplete(resolvedStatus) }
      let status = device.status(of: main)
      guard status == Self.complete else { throw .framebufferIncomplete(status) }
    }

    private func destroy() {
      if framebuffer != 0 { device.deleteFramebuffer(framebuffer) }
      if let resolveFramebuffer { device.deleteFramebuffer(resolveFramebuffer) }
      if let colorRenderbuffer { device.deleteRenderbuffer(colorRenderbuffer) }
      if depthStencil != 0 { device.deleteRenderbuffer(depthStencil) }
      framebuffer = 0
      resolveFramebuffer = nil
      colorRenderbuffer = nil
      depthStencil = 0
      texture = nil
    }

    /// `GL_FRAMEBUFFER_COMPLETE`.
    static let complete = 36053
  }
}
