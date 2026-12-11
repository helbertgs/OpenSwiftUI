//
// ImageDecoder.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import Foundation
import OpenSTB
import Synchronization

/// Decodes PNG, JPEG and other formats that stb_image reads into a `GraphicsImage`.
enum ImageDecoder {
    /// Decodes `data`. Invalid data gives an empty image, which draws nothing.
    static func decode(_ data: Data, scale: Double = 1) -> GraphicsImage {
        var width: Int32 = 0
        var height: Int32 = 0
        var channels: Int32 = 0
        let pixels: UnsafeMutablePointer<UInt8>? = data.withUnsafeBytes { raw in
            guard let base = raw.bindMemory(to: UInt8.self).baseAddress, raw.count > 0,
                  raw.count <= Int(Int32.max)
            else { return nil }
            return stbi_load_from_memory(base, Int32(raw.count), &width, &height, &channels, 0)
        }
        guard let pixels, width > 0, height > 0, (1 ... 4).contains(channels) else {
            return .empty(scale: scale)
        }
        defer { stbi_image_free(pixels) }
        let w = Int(width)
        let h = Int(height)
        let c = Int(channels)
        let source = UnsafeBufferPointer(start: pixels, count: w * h * c)

        func premultiply(_ value: UInt8, _ alpha: UInt8) -> UInt8 {
            alpha == 255 ? value : UInt8((Int(value) * Int(alpha) + 127) / 255)
        }

        switch c {
        case 1:
            return GraphicsImage(
                width: w, height: h, scale: scale, pixelFormat: .gray8, pixels: Array(source),
            )
        case 2:
            var out = [UInt8](repeating: 0, count: w * h * 4)
            for i in 0 ..< (w * h) {
                let g = source[i * 2]
                let a = source[i * 2 + 1]
                let p = premultiply(g, a)
                out[i * 4] = p
                out[i * 4 + 1] = p
                out[i * 4 + 2] = p
                out[i * 4 + 3] = a
            }
            return GraphicsImage(width: w, height: h, scale: scale, pixels: out)
        case 3:
            var out = [UInt8](repeating: 255, count: w * h * 4)
            for i in 0 ..< (w * h) {
                out[i * 4] = source[i * 3]
                out[i * 4 + 1] = source[i * 3 + 1]
                out[i * 4 + 2] = source[i * 3 + 2]
            }
            return GraphicsImage(width: w, height: h, scale: scale, pixels: out, isOpaque: true)
        default:
            var out = [UInt8](repeating: 0, count: w * h * 4)
            for i in 0 ..< (w * h) {
                let a = source[i * 4 + 3]
                out[i * 4] = premultiply(source[i * 4], a)
                out[i * 4 + 1] = premultiply(source[i * 4 + 1], a)
                out[i * 4 + 2] = premultiply(source[i * 4 + 2], a)
                out[i * 4 + 3] = a
            }
            return GraphicsImage(width: w, height: h, scale: scale, pixels: out)
        }
    }
}

/// Finds and decodes images in a bundle, and keeps the result.
enum NamedImageLoader {
    private static let cache = Mutex<[String: GraphicsImage]>([:])

    /// The file extensions tried after the bare name.
    static let extensions = ["png", "jpg", "jpeg"]

    /// The image called `name` in `bundle`, or `nil` when there is none.
    static func load(name: String, in bundle: Bundle) -> GraphicsImage? {
        let key = bundle.bundlePath + "\u{0}" + name
        if let cached = cache.withLock({ $0[key] }) { return cached }
        guard let url = locate(name: name, in: bundle), let data = try? Data(contentsOf: url) else {
            return nil
        }
        let image = ImageDecoder.decode(data, scale: scale(of: url))
        guard !image.isEmpty else { return nil }
        cache.withLock { $0[key] = image }
        return image
    }

    /// Looks for `name`, then `name.png`, `name.jpg` and `name.jpeg`.
    static func locate(name: String, in bundle: Bundle) -> URL? {
        if !(name as NSString).pathExtension.isEmpty {
            let base = (name as NSString).deletingPathExtension
            let ext = (name as NSString).pathExtension
            if let url = bundle.url(forResource: base, withExtension: ext) { return url }
        }
        if let url = bundle.url(forResource: name, withExtension: nil) { return url }
        for ext in extensions {
            if let url = bundle.url(forResource: name, withExtension: ext) { return url }
        }
        return nil
    }

    /// The scale in a `@2x` or `@3x` suffix.
    static func scale(of url: URL) -> Double {
        let base = url.deletingPathExtension().lastPathComponent
        if base.hasSuffix("@3x") { return 3 }
        if base.hasSuffix("@2x") { return 2 }
        return 1
    }

    /// Forgets every cached image.
    static func removeAll() { cache.withLock { $0.removeAll() } }
}
