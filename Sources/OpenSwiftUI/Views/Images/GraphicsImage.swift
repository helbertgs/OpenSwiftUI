//
// GraphicsImage.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import OpenSpatial
import Synchronization

/// A bitmap with immutable pixels: premultiplied, sRGB-encoded, top row first.
///
/// This is internal on purpose: no public API exposes pixels (D-9). Every `GraphicsImage` has its own `identity`,
/// which caches (textures, glyph pages) use as a key.
final class GraphicsImage: Sendable, Hashable {
    func hash(into hasher: inout Hasher) { hasher.combine(identity) }

    /// Two images are equal when they are the same instance.
    static func == (lhs: GraphicsImage, rhs: GraphicsImage) -> Bool { lhs === rhs }

    /// The width, in pixels.
    let width: Int

    /// The height, in pixels.
    let height: Int

    /// Device pixels per point the image was made for.
    let scale: Double

    /// Whether every pixel is opaque.
    let isOpaque: Bool

    /// How `pixels` is laid out.
    let pixelFormat: Pixel.Format

    /// The pixel bytes, top row first.
    let pixels: [UInt8]

    /// A number no other instance has.
    let identity: Int

    private static let counter = Atomic<Int>(0)

    init(
        width: Int, height: Int, scale: Double = 1, pixelFormat: Pixel.Format = .rgba8Premultiplied,
        pixels: [UInt8], isOpaque: Bool? = nil,
    ) {
        precondition(
            width >= 0 && height >= 0 && pixels.count == width * height * pixelFormat.bytesPerPixel,
            "pixel count does not match the size",
        )
        self.width = width
        self.height = height
        self.scale = scale
        self.pixelFormat = pixelFormat
        self.pixels = pixels
        identity = Self.counter.add(1, ordering: .relaxed).newValue
        if let isOpaque {
            self.isOpaque = isOpaque
        } else {
            switch pixelFormat {
            case .gray8: self.isOpaque = true
            case .alpha8: self.isOpaque = pixels.allSatisfy { $0 == 255 }
            case .rgba8Premultiplied:
                var opaque = true
                var i = 3
                while i < pixels.count {
                    if pixels[i] != 255 {
                        opaque = false
                        break
                    }
                    i += 4
                }
                self.isOpaque = opaque
            }
        }
    }

    /// An image with no pixels. It draws nothing.
    static func empty(scale: Double = 1) -> GraphicsImage {
        GraphicsImage(width: 0, height: 0, scale: scale, pixels: [])
    }

    /// A copy of a surface's pixels.
    convenience init(surface: Pixel.Surface, scale: Double = 1, isOpaque: Bool? = nil) {
        self.init(
            width: surface.width, height: surface.height, scale: scale, pixelFormat: surface.format,
            pixels: surface.bytes, isOpaque: isOpaque,
        )
    }

    /// Whether the image has no pixels.
    var isEmpty: Bool { width == 0 || height == 0 }

    /// The size in points.
    var pointSize: Size3D { Size3D(width: Double(width) / scale, height: Double(height) / scale) }

    /// The stored pixel at a position, or `nil` outside the image.
    func pixel(x: Int, y: Int) -> Pixel? {
        guard x >= 0, x < width, y >= 0, y < height else { return nil }
        let o = (y * width + x) * pixelFormat.bytesPerPixel
        switch pixelFormat {
        case .rgba8Premultiplied:
            return .init(red: pixels[o], green: pixels[o + 1], blue: pixels[o + 2], alpha: pixels[o + 3])
        case .gray8: return .init(red: pixels[o], green: pixels[o], blue: pixels[o], alpha: 255)
        case .alpha8: return .init(red: 0, green: 0, blue: 0, alpha: pixels[o])
        }
    }
}
