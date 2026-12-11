//
// OpenGL+Texture.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

extension Rendering.OpenGL {
  /// One GL texture. It deletes itself with the object.
  @MainActor
  final class Texture {

    /// The GL texture id.
    let identifier: Int
    let width: Int
    let height: Int
    let format: Rendering.OpenGL.TextureFormat
    let swizzle: Rendering.OpenGL.TextureSwizzle

    /// How many times the pixels were replaced since creation. A page of an atlas compares this with its own generation.
    private(set) var uploadedGeneration: Int

    private let device: any Rendering.OpenGL.Device
    private var filter: Rendering.OpenGL.TextureFilter?
    private var wrap: Rendering.OpenGL.TextureWrap?

    /// The bytes the texture takes on the GPU.
    var byteCount: Int { width * height * (format == .srgba8 ? 4 : 1) }

    /// Allocates a texture of `width × height`, with `bytes` when given.
    ///
    /// - Throws: `textureTooLarge` above the device limit, or when the driver reports an error.
    init(
      device: any Rendering.OpenGL.Device, width: Int, height: Int, format: Rendering.OpenGL.TextureFormat,
      swizzle: Rendering.OpenGL.TextureSwizzle = .identity, bytes: [UInt8]?, generation: Int = 0
    ) throws(RenderingError) {
      guard width <= device.maxTextureSize, height <= device.maxTextureSize else {
        throw .textureTooLarge(width: width, height: height)
      }
      guard let identifier = device.createTexture() else {
        throw .textureTooLarge(width: width, height: height)
      }
      // Errors that earlier code left behind are not this upload's.
      _ = device.takeError()
      device.allocate(
        texture: identifier, width: width, height: height, format: format, swizzle: swizzle,
        bytes: bytes)
      guard device.takeError() == 0 else {
        device.deleteTexture(identifier)
        throw .textureTooLarge(width: width, height: height)
      }
      self.device = device
      self.identifier = identifier
      self.width = width
      self.height = height
      self.format = format
      self.swizzle = swizzle
      self.uploadedGeneration = generation
    }

    isolated deinit {
      device.deleteTexture(identifier)
    }

    /// Replaces the whole texture with `bytes` and records `generation`.
    func replace(with bytes: [UInt8], generation: Int) {
      device.update(
        texture: identifier, x: 0, y: 0, width: width, height: height, format: format, bytes: bytes)
      uploadedGeneration = generation
    }

    /// Sets the filter and wrap mode. The driver is called only when something changed.
    func setSampling(filter newFilter: Rendering.OpenGL.TextureFilter, wrap newWrap: Rendering.OpenGL.TextureWrap = .clamp) {
      guard filter != newFilter || wrap != newWrap else { return }
      device.setSampling(texture: identifier, filter: newFilter, wrap: newWrap)
      filter = newFilter
      wrap = newWrap
    }

    /// Binds the texture to `unit`.
    func bind(unit: Int = 0) {
      device.bind(texture: identifier, unit: unit)
    }
  }
}
