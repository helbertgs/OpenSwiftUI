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
/// This is internal on purpose: no ordinary public API exposes pixels (D-9). Every `GraphicsImage` has its own `identity`,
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

/// A rasterized preview and the metadata needed to interpret its pixels.
@_spi(Preview) public struct PreviewRasterFrame: Sendable {
    /// The largest RGBA payload accepted by the software renderer: 1 GiB.
    public static let maximumPayloadByteCount = 1 << 30

    /// An error in the dimensions of a preview frame.
    public enum SizeError: Swift.Error, Equatable {
        /// A dimension is zero or negative.
        case invalidDimensions(width: Int, height: Int)
        /// The row stride or payload size overflows an integer.
        case overflow(width: Int, height: Int)
        /// The payload exceeds the supported limit.
        case payloadTooLarge(bytes: Int, maximum: Int)
    }

    /// The layout of each pixel.
    public enum PixelFormat: String, Sendable {
        /// Eight-bit red, green, blue, and alpha channels.
        case rgba8
    }

    /// The encoding of the color channels.
    public enum ColorSpace: String, Sendable {
        /// The standard sRGB color space.
        case sRGB
    }

    /// The position of the first row in the buffer.
    public enum Orientation: String, Sendable {
        /// Rows run from the top of the image to the bottom.
        case topLeft
    }

    /// The representation of the alpha channel.
    public enum AlphaMode: String, Sendable {
        /// Color channels are multiplied by alpha.
        case premultiplied
    }

    /// The pixel bytes in row-major order.
    public let pixels: [UInt8]
    /// The width in pixels.
    public let width: Int
    /// The height in pixels.
    public let height: Int
    /// The number of bytes per row.
    public let bytesPerRow: Int
    /// The content width in points.
    public let pointWidth: Double
    /// The content height in points.
    public let pointHeight: Double
    /// The number of pixels per point.
    public let scale: Double
    /// The pixel channel layout.
    public let pixelFormat: PixelFormat
    /// The color encoding.
    public let colorSpace: ColorSpace
    /// The order of rows.
    public let orientation: Orientation
    /// The alpha representation.
    public let alphaMode: AlphaMode
    /// The generation assigned by the caller.
    public let generation: UInt64
    /// The sequence assigned by the caller.
    public let sequence: UInt64

    /// Checks the RGBA payload size before a pixel buffer is allocated.
    static func validateSize(width: Int, height: Int) throws {
        guard width > 0, height > 0 else {
            throw SizeError.invalidDimensions(width: width, height: height)
        }
        let (stride, rowOverflow) = width.multipliedReportingOverflow(by: 4)
        let (bytes, totalOverflow) = stride.multipliedReportingOverflow(by: height)
        guard !rowOverflow, !totalOverflow else {
            throw SizeError.overflow(width: width, height: height)
        }
        guard bytes <= maximumPayloadByteCount else {
            throw SizeError.payloadTooLarge(bytes: bytes, maximum: maximumPayloadByteCount)
        }
    }

    /// Creates a frame from the software renderer's RGBA image.
    init(image: GraphicsImage, pointSize: Size3D, generation: UInt64, sequence: UInt64) {
        pixels = image.pixels
        width = image.width
        height = image.height
        bytesPerRow = image.width * image.pixelFormat.bytesPerPixel
        pointWidth = pointSize.width
        pointHeight = pointSize.height
        scale = image.scale
        pixelFormat = .rgba8
        colorSpace = .sRGB
        orientation = .topLeft
        alphaMode = .premultiplied
        self.generation = generation
        self.sequence = sequence
    }
}
