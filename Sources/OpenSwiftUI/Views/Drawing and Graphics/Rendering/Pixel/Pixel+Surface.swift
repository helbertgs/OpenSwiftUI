//
// Pixel+Surface.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

extension Pixel {

    /// A CPU pixel buffer. Row 0 is the top row, so the software backend writes y-down images directly.
    struct Surface : Equatable, Sendable {

            /// The width, in pixels.
        let width: Int

        /// The height, in pixels.
        let height: Int

        /// The pixel layout.
        let format: Pixel.Format

        /// The bytes of one row.
        var bytesPerRow: Int { width * format.bytesPerPixel }

        /// The pixels, top row first.
        private(set) var bytes: [UInt8]

        /// Creates a transparent (or black, for `gray8`) surface. Returns `nil` for a non-positive or overflowing size.
        init?(width: Int, height: Int, format: Pixel.Format = .rgba8Premultiplied) {
            guard width > 0, height > 0 else { return nil }
            let (pixels, overflow) = width.multipliedReportingOverflow(by: height)
            let (count, overflow2) = pixels.multipliedReportingOverflow(by: format.bytesPerPixel)
            guard !overflow, !overflow2 else { return nil }
            self.width = width
            self.height = height
            self.format = format
            self.bytes = [UInt8](repeating: 0, count: count)
        }

        /// The offset of a pixel in `bytes`, or `nil` outside the surface.
        func offset(x: Int, y: Int) -> Int? {
            guard x >= 0, x < width, y >= 0, y < height else { return nil }
            return BitmapRowOrder.storageRow(forDeviceRow: y, height: height) * bytesPerRow + x * format.bytesPerPixel
        }

        /// The pixel at a position, or `nil` outside the surface.
        func pixel(x: Int, y: Int) -> Pixel? {
            guard let o = offset(x: x, y: y) else { return nil }
            switch format {
            case .rgba8Premultiplied: return Pixel(red: bytes[o], green: bytes[o + 1], blue: bytes[o + 2], alpha: bytes[o + 3])
            case .gray8: return Pixel(red: bytes[o], green: bytes[o], blue: bytes[o], alpha: 255)
            case .alpha8: return Pixel(red: 0, green: 0, blue: 0, alpha: bytes[o])
            }
        }

        /// Stores a pixel. Returns `false` outside the surface.
        @discardableResult
        mutating func setPixel(_ pixel: Pixel, x: Int, y: Int) -> Bool {
            guard let o = offset(x: x, y: y) else { return false }
            switch format {
            case .rgba8Premultiplied:
                bytes[o] = pixel.red; bytes[o + 1] = pixel.green; bytes[o + 2] = pixel.blue; bytes[o + 3] = pixel.alpha
            case .gray8: bytes[o] = pixel.red
            case .alpha8: bytes[o] = pixel.alpha
            }
            return true
        }

        /// Sets every byte to zero.
        mutating func clear() {
            for i in bytes.indices { bytes[i] = 0 }
        }

        /// The whole surface as a region.
        var region: Pixel.Region { Pixel.Region(minX: 0, minY: 0, maxX: width, maxY: height) }
    }
}
