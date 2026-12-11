//
// GlyphAtlasTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

@testable import OpenSwiftUI
import Testing

@Suite("GlyphAtlas")
struct GlyphAtlasTests {
    private func glyph(_ index: UInt32, _ width: Int, _ height: Int, value: UInt8 = 200) -> Font.Glyph {
        Font.Glyph(index: index, advance: Double(width), bearingX: 0, bearingY: height, width: width, height: height,
                   bitmap: [UInt8](repeating: value, count: width * height))
    }

    @Test func `packs glyphs and sets their UVs`() throws {
        var atlas = Font.Atlas(face: 1, pixelSize: 16)
        let added = atlas.add(glyph: glyph(5, 10, 20))
        let packed = try #require(added)
        let side = Double(Font.Atlas.pageSide)
        #expect(packed.uv.u0 == 1 / side) // 1 px of padding
        #expect(packed.uv.v0 == 1 / side)
        #expect(packed.uv.u1 == 11 / side)
        #expect(packed.uv.v1 == 21 / side)
        #expect(atlas.count == 1)
        #expect(atlas.pages.count == 1)
    }

    @Test func `pages are alpha 8 squares of 1024`() {
        var atlas = Font.Atlas()
        atlas.add(glyph: glyph(1, 4, 4))
        #expect(atlas.pages[0].pixels.count == 1024 * 1024)
    }

    @Test func `glyph pixels land where placement says and padding stays empty`() throws {
        var atlas = Font.Atlas()
        atlas.add(glyph: glyph(1, 3, 2, value: 90))
        let placement = try #require(atlas.placements[1])
        let page = atlas.pages[0]
        let side = Font.Atlas.pageSide
        #expect(page.pixels[placement.y * side + placement.x] == 90)
        #expect(page.pixels[(placement.y + 1) * side + placement.x + 2] == 90)
        #expect(page.pixels[(placement.y - 1) * side + placement.x] == 0)
        #expect(page.pixels[placement.y * side + placement.x - 1] == 0)
        #expect(page.pixels[placement.y * side + placement.x + 3] == 0)
    }

    @Test func `glyphs on the same shelf do not overlap and keep A gap`() throws {
        var atlas = Font.Atlas()
        atlas.add(glyph: glyph(1, 10, 10))
        atlas.add(glyph: glyph(2, 10, 10))
        let a = try #require(atlas.placements[1]), b = try #require(atlas.placements[2])
        #expect(a.y == b.y)
        #expect(b.x - (a.x + a.width) >= 2 * Font.Atlas.padding)
    }

    @Test func `a full shelf opens the next one`() throws {
        var atlas = Font.Atlas()
        atlas.add(glyph: glyph(1, 600, 10))
        atlas.add(glyph: glyph(2, 600, 10))
        let a = try #require(atlas.placements[1]), b = try #require(atlas.placements[2])
        #expect(b.y > a.y)
        #expect(b.page == 0)
    }

    @Test func `page identity is stable across additions`() {
        var atlas = Font.Atlas(face: 7, pixelSize: 24)
        atlas.add(glyph: glyph(1, 8, 8))
        let identity = atlas.pages[0].identity
        for i in 2 ... 50 { atlas.add(glyph: glyph(UInt32(i), 8, 8)) }
        #expect(atlas.pages[0].identity == identity)
        #expect(identity == Font.Atlas.PageIdentity(face: 7, pixelSize: 24, index: 0))
    }

    @Test func `generation grows only when glyphs are added`() {
        var atlas = Font.Atlas()
        atlas.add(glyph: glyph(1, 8, 8))
        let first = atlas.pages[0].generation
        atlas.add(glyph: glyph(2, 8, 8))
        let second = atlas.pages[0].generation
        atlas.add(glyph: glyph(2, 8, 8)) // already packed
        #expect(second > first)
        #expect(atlas.pages[0].generation == second)
    }

    @Test func `overflow opens A second page with its own identity`() {
        var atlas = Font.Atlas(face: 3, pixelSize: 10)
        // 1000×1000 glyphs fit one per page.
        atlas.add(glyph: glyph(1, 1000, 1000))
        atlas.add(glyph: glyph(2, 1000, 1000))
        #expect(atlas.pages.count == 2)
        #expect(atlas.placements[2]?.page == 1)
        #expect(atlas.pages[1].identity.index == 1)
        #expect(atlas.pages[0].identity != atlas.pages[1].identity)
    }

    @Test func `glyphs larger than A page are rejected`() {
        var atlas = Font.Atlas()
        let rejected = atlas.add(glyph: glyph(1, 1024, 10)) // padding makes it 1026 wide
        #expect(rejected == nil)
        #expect(atlas.count == 0)
    }

    @Test func `empty glyphs are not stored`() {
        var atlas = Font.Atlas()
        let result = atlas.add(glyph: Font.Glyph(index: 9, advance: 5))
        #expect(result?.advance == 5)
        #expect(atlas.count == 0)
        #expect(atlas.pages.isEmpty)
    }

    @Test func `adding the same glyph twice keeps its place`() {
        var atlas = Font.Atlas()
        let first = atlas.add(glyph: glyph(1, 8, 8))
        let second = atlas.add(glyph: glyph(1, 8, 8))
        #expect(first?.uv == second?.uv)
        #expect(atlas.count == 1)
    }

    @Test func `lookup and clear`() {
        var atlas = Font.Atlas()
        let source = glyph(1, 8, 8)
        atlas.add(glyph: source)
        #expect(atlas.contains(1))
        #expect(atlas.glyph(1, from: source)?.uv != Font.Glyph.UVRect())
        #expect(atlas.glyph(2, from: source) == nil)
        atlas.clear()
        #expect(atlas.count == 0)
        #expect(!atlas.contains(1))
    }
}
