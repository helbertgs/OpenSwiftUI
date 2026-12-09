//
// Pixel+Format.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

extension Pixel {

    /// How the bytes of a `Pixel.Surface` are laid out.
    enum Format : Equatable, Sendable {
        /// Four bytes per pixel: sRGB-encoded red, green and blue, each multiplied by alpha, then alpha.
        case rgba8Premultiplied
        /// One byte per pixel: sRGB-encoded luminance. Alpha is always 255.
        case gray8
        /// One byte per pixel: alpha only.
        case alpha8

        /// The size of one pixel, in bytes.
        var bytesPerPixel: Int {
            switch self {
            case .rgba8Premultiplied: 4
            case .gray8, .alpha8: 1
            }
        }

        /// Whether the format keeps an alpha channel.
        var storesAlpha: Bool { self != .gray8 }

        /// Whether the format keeps color channels.
        var storesColor: Bool { self != .alpha8 }
    }
}

/// Where a row of pixels lives in memory.
enum BitmapRowOrder {
    /// The storage row of device row `y`. Device rows count from the top, and storage starts at the top row, so they match.
    static func storageRow(forDeviceRow y: Int, height: Int) -> Int { y }
}
