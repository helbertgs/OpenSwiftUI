//
// GlyphCache.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import Foundation
import Synchronization

/// Remembers rendered glyph bitmaps, so a glyph is rasterized once per face and size.
final class GlyphCache : Sendable {

    private struct Key : Hashable, Sendable {
        var face: Int
        var glyph: UInt32
        var size: UInt64
    }

    /// The cache shared by every text draw.
    static let shared = GlyphCache(limit: 1024)

    private let storage: LRUCache<Key, Font.Glyph>
    private let outlines: LRUCache<Key, Path>
    private let counters = Mutex((hits: 0, misses: 0))

    init(limit: Int = 1024) {
        storage = LRUCache(limit: limit)
        outlines = LRUCache(limit: limit)
    }

    /// The most glyphs the cache keeps.
    var limit: Int { storage.limit }

    /// The number of stored glyphs.
    var count: Int { storage.count }

    /// How often a glyph was found, and how often it had to be rendered.
    var statistics: (hits: Int, misses: Int) { counters.withLock { $0 } }

    /// The glyph of `face` at `pixelSize`, rendered on first use. Glyphs that fail to render come back as an empty glyph.
    func glyph(_ index: UInt32, in face: FontFace, pixelSize: Double) -> Font.Glyph {
        let key = Key(face: face.identity, glyph: index, size: pixelSize.bitPattern)
        if let cached = storage.value(for: key) {
            counters.withLock { $0.hits += 1 }
            return cached
        }
        counters.withLock { $0.misses += 1 }
        var glyph = face.rasterize(glyph: index, pixelSize: pixelSize) ?? Font.Glyph(index: index)
        glyph.index = index
        storage.store(glyph, for: key)
        return glyph
    }

    /// The outline of a glyph in points, from the cache when it was seen before.
    func outline(_ index: UInt32, in face: FontFace, pointSize: Double) -> Path {
        let key = Key(face: face.identity, glyph: index, size: pointSize.bitPattern)
        if let cached = outlines.value(for: key) { return cached }
        let path = face.outline(glyph: index, pointSize: pointSize)
        outlines.store(path, for: key)
        return path
    }

    /// Forgets every glyph.
    func removeAll() {
        storage.removeAll()
        outlines.removeAll()
    }
}
