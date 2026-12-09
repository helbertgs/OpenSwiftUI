//
// Font+Atlas.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import Foundation

extension Font {

    /// Glyph bitmaps of one face at one pixel size, packed into fixed-size `alpha8` pages.
    ///
    /// A page keeps the same `identity` for as long as it lives, and its `generation` grows whenever glyphs are
    /// added. A GPU texture cache can therefore key on the identity and re-upload only when the generation changed.
    struct Atlas : Equatable, Sendable {

        /// The side of every page, in pixels.
        static let pageSide = 1024

        /// Empty pixels kept around every glyph so that filtering never reads a neighbour.
        static let padding = 1

        /// Names a page. It never changes.
        struct PageIdentity : Hashable, Sendable {
            var face: Int
            var pixelSize: Double
            var index: Int
        }

        /// Where a glyph sits.
        struct Placement : Equatable, Sendable {
            var page: Int
            var x: Int
            var y: Int
            var width: Int
            var height: Int
        }

        /// One `alpha8` texture of the atlas.
        struct Page : Equatable, Sendable {
            let identity: PageIdentity
            /// Grows by one every time glyphs are added.
            private(set) var generation = 0
            /// Coverage values, `pageSide × pageSide`, top row first.
            private(set) var pixels: [UInt8]

            fileprivate var shelfY = 0
            fileprivate var shelfHeight = 0
            fileprivate var cursorX = 0

            fileprivate init(identity: PageIdentity) {
                self.identity = identity
                self.pixels = [UInt8](repeating: 0, count: Atlas.pageSide * Atlas.pageSide)
            }

            /// Tries to place a `width × height` block, padding included, on the current shelf or a new one.
            fileprivate mutating func reserve(width: Int, height: Int) -> (x: Int, y: Int)? {
                let side = Atlas.pageSide
                guard width <= side, height <= side else { return nil }
                if cursorX + width > side { // start a new shelf
                    shelfY += shelfHeight
                    shelfHeight = 0
                    cursorX = 0
                }
                guard shelfY + height <= side else { return nil }
                let origin = (x: cursorX, y: shelfY)
                cursorX += width
                shelfHeight = max(shelfHeight, height)
                return origin
            }

            fileprivate mutating func write(_ glyph: Glyph, atX x: Int, y: Int) {
                let side = Atlas.pageSide
                for row in 0..<glyph.height {
                    let destination = (y + row) * side + x
                    let source = row * glyph.width
                    pixels.replaceSubrange(destination..<destination + glyph.width, with: glyph.bitmap[source..<source + glyph.width])
                }
                generation += 1
            }
        }

        /// The face the atlas belongs to.
        let face: Int

        /// The pixel size the glyphs were rendered at.
        let pixelSize: Double

        /// The pages, in creation order. A page is never removed or reordered.
        private(set) var pages: [Page] = []

        /// Where each added glyph went.
        private(set) var placements: [UInt32: Placement] = [:]

        /// Creates an empty atlas.
        init(face: Int = 0, pixelSize: Double = 0) {
            self.face = face
            self.pixelSize = pixelSize
        }

        /// The number of packed glyphs.
        var count: Int { placements.count }

        /// Packs `glyph` and returns it with its `uv` set to the position on its page.
        ///
        /// Glyphs already in the atlas are not packed again. Glyphs without a bitmap are not stored and come back as is.
        /// Glyphs too big for a page return `nil`.
        @discardableResult
        mutating func add(glyph: Glyph) -> Glyph? {
            if let placement = placements[glyph.index] { return positioned(glyph, at: placement) }
            guard !glyph.isEmpty else { return glyph }
            let padded = (width: glyph.width + 2 * Self.padding, height: glyph.height + 2 * Self.padding)
            guard padded.width <= Self.pageSide, padded.height <= Self.pageSide else { return nil }
            var pageIndex = pages.count - 1
            var spot = pageIndex >= 0 ? pages[pageIndex].reserve(width: padded.width, height: padded.height) : nil
            if spot == nil {
                pages.append(Page(identity: PageIdentity(face: face, pixelSize: pixelSize, index: pages.count)))
                pageIndex = pages.count - 1
                spot = pages[pageIndex].reserve(width: padded.width, height: padded.height)
            }
            guard let spot else { return nil }
            let placement = Placement(page: pageIndex, x: spot.x + Self.padding, y: spot.y + Self.padding, width: glyph.width, height: glyph.height)
            pages[pageIndex].write(glyph, atX: placement.x, y: placement.y)
            placements[glyph.index] = placement
            return positioned(glyph, at: placement)
        }

        /// The packed glyph, or `nil` if it is not in the atlas.
        func glyph(_ index: UInt32, from source: Glyph) -> Glyph? {
            placements[index].map { positioned(source, at: $0) }
        }

        /// Whether the glyph was packed.
        func contains(_ index: UInt32) -> Bool { placements[index] != nil }

        /// Forgets every glyph and page.
        mutating func clear() {
            pages.removeAll()
            placements.removeAll()
        }

        private func positioned(_ glyph: Glyph, at placement: Placement) -> Glyph {
            var result = glyph
            let side = Double(Self.pageSide)
            result.uv = Glyph.UVRect(
                u0: Double(placement.x) / side, v0: Double(placement.y) / side,
                u1: Double(placement.x + placement.width) / side, v1: Double(placement.y + placement.height) / side
            )
            return result
        }
    }
}
