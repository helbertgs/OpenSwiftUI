//
// Font+Glyph.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import Foundation

extension Font {

    /// A rendered glyph. The coverage bitmap is owned by the value.
    struct Glyph : Equatable, Hashable, Sendable {

        /// The glyph id in its face.
        var index: UInt32 = 0

        /// How far the pen moves after the glyph, in pixels.
        var advance: Double = 0

        /// Pixels from the pen to the left edge of the bitmap.
        var bearingX: Int = 0

        /// Pixels from the baseline up to the top edge of the bitmap.
        var bearingY: Int = 0

        /// The size of the bitmap, in pixels.
        var width: Int = 0
        var height: Int = 0

        /// 8-bit coverage, `width × height`, top row first.
        var bitmap: [UInt8] = []

        /// Where the glyph sits in its atlas page, in `0...1`. Set when the glyph is added to an atlas.
        var uv: UVRect = UVRect()

        /// A rectangle in texture space.
        struct UVRect : Equatable, Hashable, Sendable {
            var u0 = 0.0, v0 = 0.0, u1 = 0.0, v1 = 0.0
        }

        /// Whether the glyph draws nothing (a space).
        var isEmpty: Bool { width == 0 || height == 0 }

        /// The coverage at a pixel of the bitmap.
        func coverage(x: Int, y: Int) -> UInt8 {
            guard x >= 0, x < width, y >= 0, y < height else { return 0 }
            return bitmap[y * width + x]
        }
    }
}
