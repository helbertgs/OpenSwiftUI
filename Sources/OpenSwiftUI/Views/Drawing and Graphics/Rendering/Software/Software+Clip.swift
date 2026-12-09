//
// Software+Clip.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

extension Software {

    /// The area that later drawing may touch: a pixel rectangle and, when the clip is not a pixel-aligned rectangle, a coverage per pixel.
    struct Clip : Equatable, Sendable {

        /// The pixels that can be touched. Outside it the coverage is 0.
        var region: Pixel.Region

        /// Coverage over `region`, row by row, or `nil` for full coverage everywhere in `region`.
        var values: [UInt8]?

        /// A clip that allows the whole region.
        init(region: Pixel.Region) {
            self.region = region
            self.values = nil
        }

        init(region: Pixel.Region, values: [UInt8]?) {
            self.region = region
            self.values = values
        }

        /// A clip that allows nothing.
        static let empty = Software.Clip(region: Pixel.Region(minX: 0, minY: 0, maxX: 0, maxY: 0))

        /// The coverage at a pixel, `0...255`.
        func coverage(x: Int, y: Int) -> UInt8 {
            guard x >= region.minX, x < region.maxX, y >= region.minY, y < region.maxY else { return 0 }
            guard let values else { return 255 }
            return values[(y - region.minY) * region.width + (x - region.minX)]
        }

        /// The clip limited to `other`, keeping the coverage inside it.
        func intersecting(region other: Pixel.Region) -> Software.Clip {
            guard let common = region.intersection(other) else { return .empty }
            return combining(region: common) { _, _, c in c }
        }

        /// The clip multiplied by a coverage mask. `inverse` uses `255 - mask`, over the same region as before.
        func intersecting(mask: CoverageMask?, inverse: Bool) -> Software.Clip {
            guard let mask, mask.bounds.width > 0 else { return inverse ? self : .empty }
            let newRegion: Pixel.Region
            if inverse {
                newRegion = region
            } else {
                guard let common = region.intersection(mask.bounds) else { return .empty }
                newRegion = common
            }
            return combining(region: newRegion) { x, y, c in
                let m = mask.coverage(atX: x, y: y) ?? 0
                let v = inverse ? 255 - Int(m) : Int(m)
                return UInt8((Int(c) * v + 127) / 255)
            }
        }

        /// The clip multiplied by an alpha function over some region.
        func intersecting(alpha: (Int, Int) -> UInt8, inverse: Bool) -> Software.Clip {
            combining(region: region) { x, y, c in
                let a = Int(alpha(x, y))
                return UInt8((Int(c) * (inverse ? 255 - a : a) + 127) / 255)
            }
        }

        private func combining(region newRegion: Pixel.Region, _ f: (Int, Int, UInt8) -> UInt8) -> Software.Clip {
            var out = [UInt8](repeating: 0, count: newRegion.width * newRegion.height)
            var i = 0
            for y in newRegion.minY..<newRegion.maxY {
                for x in newRegion.minX..<newRegion.maxX {
                    out[i] = f(x, y, coverage(x: x, y: y))
                    i += 1
                }
            }
            return Software.Clip(region: newRegion, values: out)
        }
    }
}
