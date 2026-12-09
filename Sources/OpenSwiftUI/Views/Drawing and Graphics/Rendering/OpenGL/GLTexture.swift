//
// GLTexture.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

/// One GL texture. It deletes itself with the object.
@MainActor
final class GLTexture {

    /// The GL texture id.
    let identifier: Int
    let width: Int
    let height: Int
    let format: GLTextureFormat
    let swizzle: GLTextureSwizzle

    /// How many times the pixels were replaced since creation. A page of an atlas compares this with its own generation.
    private(set) var uploadedGeneration: Int

    private let device: any GLDevice
    private var filter: GLTextureFilter?
    private var wrap: GLTextureWrap?

    /// The bytes the texture takes on the GPU.
    var byteCount: Int { width * height * (format == .srgba8 ? 4 : 1) }

    /// Allocates a texture of `width × height`, with `bytes` when given.
    ///
    /// - Throws: `textureTooLarge` above the device limit, or when the driver reports an error.
    init(device: any GLDevice, width: Int, height: Int, format: GLTextureFormat, swizzle: GLTextureSwizzle = .identity, bytes: [UInt8]?, generation: Int = 0) throws(RenderingError) {
        guard width <= device.maxTextureSize, height <= device.maxTextureSize else {
            throw .textureTooLarge(width: width, height: height)
        }
        guard let identifier = device.createTexture() else {
            throw .textureTooLarge(width: width, height: height)
        }
        // Errors that earlier code left behind are not this upload's.
        _ = device.takeError()
        device.allocate(texture: identifier, width: width, height: height, format: format, swizzle: swizzle, bytes: bytes)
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
        device.update(texture: identifier, x: 0, y: 0, width: width, height: height, format: format, bytes: bytes)
        uploadedGeneration = generation
    }

    /// Sets the filter and wrap mode. The driver is called only when something changed.
    func setSampling(filter newFilter: GLTextureFilter, wrap newWrap: GLTextureWrap = .clamp) {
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

/// Turns pixels into what the GPU wants.
enum GLTextureLoader {

    /// The bytes and layout to upload.
    struct Prepared : Equatable, Sendable {
        var width: Int
        var height: Int
        var format: GLTextureFormat
        var swizzle: GLTextureSwizzle
        var bytes: [UInt8]
        /// Whether the color channels hold straight (not premultiplied) alpha.
        var isStraightAlpha: Bool
        /// Whether the red channel holds sRGB-encoded gray, which the shader must decode.
        var isEncodedGray: Bool
    }

    /// Prepares an image.
    ///
    /// - `rgba8Premultiplied`: software stores `encode(straight) * alpha`. The loader divides by alpha again, so the hardware's sRGB decode
    ///   yields the straight linear color and the shader multiplies by alpha.
    /// - `gray8` and `alpha8`: one `R8` byte with a swizzle.
    static func prepare(_ image: GraphicsImage) -> Prepared {
        switch image.pixelFormat {
        case .gray8:
            return Prepared(width: image.width, height: image.height, format: .r8, swizzle: .gray, bytes: image.pixels, isStraightAlpha: false, isEncodedGray: true)
        case .alpha8:
            return Prepared(width: image.width, height: image.height, format: .r8, swizzle: .alpha, bytes: image.pixels, isStraightAlpha: false, isEncodedGray: false)
        case .rgba8Premultiplied:
            return Prepared(width: image.width, height: image.height, format: .srgba8, swizzle: .identity, bytes: straight(image.pixels), isStraightAlpha: true, isEncodedGray: false)
        }
    }

    /// The bytes of premultiplied pixels with color divided by alpha.
    static func straight(_ premultiplied: [UInt8]) -> [UInt8] {
        var out = premultiplied
        var i = 0
        while i + 3 < out.count {
            let a = Int(out[i + 3])
            if a == 0 {
                out[i] = 0; out[i + 1] = 0; out[i + 2] = 0
            } else if a != 255 {
                for c in 0..<3 { out[i + c] = UInt8(min(255, (Int(out[i + c]) * 255 + a / 2) / a)) }
            }
            i += 4
        }
        return out
    }
}

/// Uploads each image and each atlas page once, and keeps the textures until a byte budget runs out.
///
/// Images are keyed by `GraphicsImage.identity`. Atlas pages are keyed by their `PageIdentity`; when a page's `generation`
/// grows, its pixels are sent again with `glTexSubImage2D` into the same texture.
@MainActor
final class GLTextureCache {

    private enum Key : Hashable {
        case image(Int)
        case page(Font.Atlas.PageIdentity)
    }

    private struct Entry {
        let texture: GLTexture
        var lastUse: Int
        let prepared: GLTextureLoader.Prepared?
    }

    private let device: any GLDevice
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

    init(device: any GLDevice, byteBudget: Int = 256 << 20) {
        self.device = device
        self.byteBudget = byteBudget
    }

    /// The texture of `image`, uploaded on first use. `isStraightAlpha` and `isEncodedGray` tell the shader how to read it.
    func texture(for image: GraphicsImage) throws(RenderingError) -> (texture: GLTexture, prepared: GLTextureLoader.Prepared) {
        let key = Key.image(image.identity)
        clock += 1
        if var entry = entries[key], let prepared = entry.prepared {
            entry.lastUse = clock
            entries[key] = entry
            return (entry.texture, prepared)
        }
        var prepared = GLTextureLoader.prepare(image)
        let texture = try GLTexture(device: device, width: prepared.width, height: prepared.height, format: prepared.format, swizzle: prepared.swizzle, bytes: prepared.bytes)
        prepared.bytes = [] // The GPU has them now.
        uploadCount += 1
        entries[key] = Entry(texture: texture, lastUse: clock, prepared: prepared)
        trim(keeping: key)
        return (texture, prepared)
    }

    /// The texture of an atlas page. It is uploaded on first use and updated when `page.generation` grew.
    func texture(for page: Font.Atlas.Page) throws(RenderingError) -> GLTexture {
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
        let texture = try GLTexture(device: device, width: side, height: side, format: .r8, bytes: page.pixels, generation: page.generation)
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
        for (key, entry) in entries.sorted(by: { $0.value.lastUse < $1.value.lastUse }) where key != keep {
            guard total > byteBudget else { break }
            total -= entry.texture.byteCount
            entries[key] = nil
        }
    }
}
