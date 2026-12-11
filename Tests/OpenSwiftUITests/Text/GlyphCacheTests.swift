//
// GlyphCacheTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import Foundation
@testable import OpenSwiftUI
import Testing

@Suite("GlyphCache")
struct GlyphCacheTests {
    @Test func `rasterizes A glyph with bearings and advance`() throws {
        let face = try FontFixtures.tinyFace()
        let glyph = try #require(face.rasterize(glyph: face.glyphIndex(for: "A"), pixelSize: 100))
        // "A" is a 400 × 700 unit box sitting on the baseline.
        #expect(glyph.advance == 70)
        #expect(glyph.width == 40)
        #expect(glyph.height == 70)
        #expect(glyph.bearingX == 0)
        #expect(glyph.bearingY == 70)
        #expect(glyph.bitmap.count == 40 * 70)
    }

    @Test func `a box is fully covered inside`() throws {
        let face = try FontFixtures.tinyFace()
        let glyph = try #require(face.rasterize(glyph: 1, pixelSize: 100))
        #expect(glyph.coverage(x: 20, y: 35) == 255)
        #expect(glyph.coverage(x: -1, y: 0) == 0)
        #expect(glyph.coverage(x: 0, y: 70) == 0)
    }

    @Test func `space like glyphs have an advance but no bitmap`() throws {
        let glyph = try #require(try FontFixtures.tinyFace().rasterize(glyph: 0, pixelSize: 100))
        #expect(glyph.isEmpty)
        #expect(glyph.advance == 50)
    }

    @Test func `rejects invalid sizes`() throws {
        let face = try FontFixtures.tinyFace()
        #expect(face.rasterize(glyph: 1, pixelSize: 0) == nil)
        #expect(face.rasterize(glyph: 1, pixelSize: .nan) == nil)
        #expect(face.rasterize(glyph: 1, pixelSize: -4) == nil)
    }

    @Test func `bitmaps outlive the face`() throws {
        var glyph: Font.Glyph?
        do {
            let face = try FontFixtures.tinyFace()
            glyph = face.rasterize(glyph: 1, pixelSize: 50)
        }
        #expect(glyph?.bitmap.contains(255) == true)
    }

    @Test func `second lookup is A hit`() throws {
        let face = try FontFixtures.tinyFace()
        let cache = GlyphCache(limit: 8)
        let first = cache.glyph(1, in: face, pixelSize: 40)
        let second = cache.glyph(1, in: face, pixelSize: 40)
        #expect(first == second)
        #expect(cache.statistics.misses == 1)
        #expect(cache.statistics.hits == 1)
    }

    @Test func `size and face are part of the key`() throws {
        let a = try FontFixtures.tinyFace(), b = try FontFixtures.tinyFace()
        let cache = GlyphCache(limit: 8)
        _ = cache.glyph(1, in: a, pixelSize: 40)
        _ = cache.glyph(1, in: a, pixelSize: 41)
        _ = cache.glyph(1, in: b, pixelSize: 40)
        #expect(cache.count == 3)
        #expect(cache.statistics.hits == 0)
    }

    @Test func `least recently used glyph is evicted`() throws {
        let face = try FontFixtures.tinyFace()
        let cache = GlyphCache(limit: 2)
        _ = cache.glyph(1, in: face, pixelSize: 10)
        _ = cache.glyph(2, in: face, pixelSize: 10)
        _ = cache.glyph(1, in: face, pixelSize: 10) // glyph 2 is now the oldest
        _ = cache.glyph(0, in: face, pixelSize: 10)
        #expect(cache.count == 2)
        let before = cache.statistics.misses
        _ = cache.glyph(1, in: face, pixelSize: 10)
        #expect(cache.statistics.misses == before)
        _ = cache.glyph(2, in: face, pixelSize: 10)
        #expect(cache.statistics.misses == before + 1)
    }

    @Test func `remove all empties the cache`() throws {
        let face = try FontFixtures.tinyFace()
        let cache = GlyphCache()
        _ = cache.glyph(1, in: face, pixelSize: 10)
        cache.removeAll()
        #expect(cache.count == 0)
        #expect(cache.limit == 1024)
    }

    @Test func `concurrent lookups agree`() async throws {
        let face = try FontFixtures.tinyFace()
        let cache = GlyphCache(limit: 16)
        let sizes = await withTaskGroup(of: Int.self) { group in
            for _ in 0 ..< 32 { group.addTask { cache.glyph(1, in: face, pixelSize: 30).width } }
            return await group.reduce(into: Set<Int>()) { $0.insert($1) }
        }
        #expect(sizes.count == 1)
    }
}
