//
// OpenGL+TextureCache.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

extension Rendering.OpenGL {
  /// Uploads each image and each atlas page once, and keeps the textures until a byte budget runs out.
  ///
  /// Images are keyed by `GraphicsImage.identity`. Atlas pages are keyed by their `PageIdentity`; when a page's `generation`
  /// grows, its pixels are sent again with `glTexSubImage2D` into the same texture.
  @MainActor
  final class TextureCache {

    private enum Key: Hashable {
      case image(Int)
      case page(Font.Atlas.PageIdentity)
    }

    private struct Entry {
      let texture: Rendering.OpenGL.Texture
      var lastUse: Int
      let prepared: Rendering.OpenGL.TextureLoader.Prepared?
    }

    private let device: any Rendering.OpenGL.Device
    private var entries: [Key: Entry] = [:]
    private var clock = 0

    /// The most GPU bytes the cache keeps. The texture being returned is never evicted.
    var byteBudget: Int

    /// How many uploads happened: new textures plus sub-image updates.
    private(set) var uploadCount = 0

    /// How many textures are cached.
    var count: Int { entries.count }

    /// The GPU bytes of every cached texture.
    var byteCount: Int { entries.values.reduce(0) { $0 + $1.texture.byteCount } }

    init(device: any Rendering.OpenGL.Device, byteBudget: Int = 256 << 20) {
      self.device = device
      self.byteBudget = byteBudget
    }

    /// The texture of `image`, uploaded on first use. `isStraightAlpha` and `isEncodedGray` tell the shader how to read it.
    func texture(for image: GraphicsImage) throws(RenderingError) -> (
      texture: Rendering.OpenGL.Texture, prepared: Rendering.OpenGL.TextureLoader.Prepared
    ) {
      let key = Key.image(image.identity)
      clock += 1
      if var entry = entries[key], let prepared = entry.prepared {
        entry.lastUse = clock
        entries[key] = entry
        return (entry.texture, prepared)
      }
      var prepared = Rendering.OpenGL.TextureLoader.prepare(image)
      let texture = try Rendering.OpenGL.Texture(
        device: device, width: prepared.width, height: prepared.height, format: prepared.format,
        swizzle: prepared.swizzle, bytes: prepared.bytes)
      prepared.bytes = []  // The GPU has them now.
      uploadCount += 1
      entries[key] = Entry(texture: texture, lastUse: clock, prepared: prepared)
      trim(keeping: key)
      return (texture, prepared)
    }

    /// The texture of an atlas page. It is uploaded on first use and updated when `page.generation` grew.
    func texture(for page: Font.Atlas.Page) throws(RenderingError) -> Rendering.OpenGL.Texture {
      let key = Key.page(page.identity)
      clock += 1
      if var entry = entries[key] {
        entry.lastUse = clock
        entries[key] = entry
        if entry.texture.uploadedGeneration != page.generation {
          entry.texture.replace(with: page.pixels, generation: page.generation)
          uploadCount += 1
        }
        return entry.texture
      }
      let side = Font.Atlas.pageSide
      let texture = try Rendering.OpenGL.Texture(
        device: device, width: side, height: side, format: .r8, bytes: page.pixels,
        generation: page.generation)
      texture.setSampling(filter: .nearest)
      uploadCount += 1
      entries[key] = Entry(texture: texture, lastUse: clock, prepared: nil)
      trim(keeping: key)
      return texture
    }

    /// Forgets every texture.
    func removeAll() {
      entries.removeAll()
    }

    private func trim(keeping keep: Key) {
      var total = byteCount
      guard total > byteBudget else { return }
      for (key, entry) in entries.sorted(by: { $0.value.lastUse < $1.value.lastUse })
      where key != keep {
        guard total > byteBudget else { break }
        total -= entry.texture.byteCount
        entries[key] = nil
      }
    }
  }
}
