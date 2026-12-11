//
// SoftwareTextTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import OpenSpatial
@testable import OpenSwiftUI
import Testing

/// Draws text with `tiny-test.ttf` at 100 pt: "A" is a 40 × 70 box whose bottom is on the baseline, 80 below the top of the line.
@Suite("SoftwareText")
struct SoftwareTextTests {
    typealias S = SoftwareTestSupport

    private func render(width: Double = 200, height: Double = 150, _ body: (inout GraphicsContext) -> Void) throws -> Pixel.Surface {
        try S.render(width: width, height: height, body)
    }

    private func covered(_ surface: Pixel.Surface, x: Int, y: Int) -> Bool {
        (surface.pixel(x: x, y: y)?.alpha ?? 0) > 127
    }

    @Test func `glyph sits above its baseline`() throws {
        let s = try render { $0.draw(FontFixtures.text("A"), in: Rect3D(x: 0, y: 0, width: 200, height: 150)) }
        // The baseline is 80 below the top, the box is 70 tall: rows 10 ..< 80.
        #expect(covered(s, x: 20, y: 10))
        #expect(covered(s, x: 20, y: 79))
        #expect(!covered(s, x: 20, y: 9))
        #expect(!covered(s, x: 20, y: 80))
        #expect(!covered(s, x: 40, y: 40))
    }

    @Test func `row order is top first`() throws {
        let s = try render { $0.draw(FontFixtures.text("A"), in: Rect3D(x: 0, y: 0, width: 200, height: 150)) }
        let topRow = (0 ..< 200).filter { covered(s, x: $0, y: 12) }.count
        #expect(topRow == 40)
        #expect(s.pixel(x: 20, y: 140)?.alpha == 0)
    }

    @Test func `at point with anchor places the text bounds`() throws {
        // "A" is 70 wide and 120 tall, so a center anchor at (100, 50) puts the line top at -10.
        let s = try render { $0.draw(FontFixtures.text("A"), at: Point3D(x: 100, y: 50), anchor: .center) }
        #expect(covered(s, x: 80, y: 30))
        #expect(!covered(s, x: 50, y: 30))
        let topLeading = try render { $0.draw(FontFixtures.text("A"), at: Point3D(x: 20, y: 10), anchor: .topLeading) }
        #expect(covered(topLeading, x: 25, y: 30))
        #expect(!covered(topLeading, x: 15, y: 30))
    }

    @Test func `foreground style colors the glyphs`() throws {
        let s = try render { $0.draw(FontFixtures.text("A").foregroundStyle(Color.blue), in: Rect3D(x: 0, y: 0, width: 200, height: 150)) }
        let pixel = try #require(s.pixel(x: 20, y: 40))
        #expect(pixel.blue > pixel.red && pixel.blue > pixel.green)
    }

    @Test func `resolved text shading fills uncolored text`() throws {
        let s = try render {
            var text = $0.resolve(FontFixtures.text("A"))
            text.shading = .color(.green)
            $0.draw(text, in: Rect3D(x: 0, y: 0, width: 200, height: 150))
        }
        let pixel = try #require(s.pixel(x: 20, y: 40))
        #expect(pixel.green > pixel.red && pixel.green > pixel.blue)
    }

    @Test func `a gradient shading runs across the text`() throws {
        let s = try render {
            var text = $0.resolve(FontFixtures.text("AI"))
            text.shading = .linearGradient(Gradient(colors: [.red, .blue]), startPoint: Point3D(x: 0, y: 0), endPoint: Point3D(x: 105, y: 0))
            $0.draw(text, in: Rect3D(x: 0, y: 0, width: 200, height: 150))
        }
        let left = try #require(s.pixel(x: 5, y: 40)), right = try #require(s.pixel(x: 75, y: 40))
        #expect(left.red > left.blue)
        #expect(right.blue > right.red)
    }

    @Test func `opacity applies to text`() throws {
        let s = try render {
            $0.opacity = 0.5
            $0.draw(FontFixtures.text("A"), in: Rect3D(x: 0, y: 0, width: 200, height: 150))
        }
        let alpha = try #require(s.pixel(x: 20, y: 40)).alpha
        #expect(abs(Int(alpha) - 128) <= 2)
    }

    @Test func `clips apply to text`() throws {
        let s = try render {
            $0.clip(to: Path(Rect3D(x: 0, y: 0, width: 20, height: 150)))
            $0.draw(FontFixtures.text("A"), in: Rect3D(x: 0, y: 0, width: 200, height: 150))
        }
        #expect(covered(s, x: 10, y: 40))
        #expect(!covered(s, x: 30, y: 40))
    }

    @Test func `underline and strikethrough add bars`() throws {
        let plain = try render { $0.draw(FontFixtures.text("A"), in: Rect3D(x: 0, y: 0, width: 200, height: 150)) }
        let underlined = try render { $0.draw(FontFixtures.text("A").underline(), in: Rect3D(x: 0, y: 0, width: 200, height: 150)) }
        let struck = try render { $0.draw(FontFixtures.text("A").strikethrough(), in: Rect3D(x: 0, y: 0, width: 200, height: 150)) }
        // Underline: 12 below the baseline (row 92), 6.25 thick.
        #expect(!covered(plain, x: 20, y: 94) && covered(underlined, x: 20, y: 94))
        // Strikethrough: 30 above the baseline (row 50); the bar spans the 70 point advance, wider than the 40 point glyph.
        #expect(!covered(plain, x: 60, y: 50) && covered(struck, x: 60, y: 50))
    }

    @Test func `uniform scale uses bitmaps at the device size`() throws {
        let s = try render(width: 200, height: 300) {
            $0.scaleBy(x: 2, y: 2)
            $0.draw(FontFixtures.text("A"), in: Rect3D(x: 0, y: 0, width: 100, height: 150))
        }
        // The box is now 80 × 140 and its bottom is on row 160.
        #expect(covered(s, x: 79, y: 20) && !covered(s, x: 81, y: 20))
        #expect(covered(s, x: 40, y: 159) && !covered(s, x: 40, y: 161))
    }

    @Test func `display scale renders at higher resolution`() throws {
        let size = Size3D(width: 100, height: 100)
        let list = GraphicsContext.record(size: size) { $0.draw(FontFixtures.text("A", size: 50), in: Rect3D(x: 0, y: 0, width: 100, height: 100)) }
        let s = try Software.Renderer.render(list, size: size, scale: 2)
        #expect(s.width == 200)
        // 20 × 35 points are 40 × 70 pixels, bottom at row 80.
        #expect(covered(s, x: 39, y: 20) && !covered(s, x: 41, y: 20))
        #expect(covered(s, x: 20, y: 79) && !covered(s, x: 20, y: 81))
    }

    @Test func `non uniform scale falls back to outlines`() throws {
        let s = try render(width: 200, height: 150) {
            $0.scaleBy(x: 2, y: 1)
            $0.draw(FontFixtures.text("A"), in: Rect3D(x: 0, y: 0, width: 100, height: 150))
        }
        #expect(covered(s, x: 70, y: 40) && !covered(s, x: 90, y: 40))
        #expect(covered(s, x: 40, y: 79) && !covered(s, x: 40, y: 80))
    }

    @Test func `outline and bitmap paths agree`() throws {
        let bitmap = try render { $0.draw(FontFixtures.text("AIA", size: 60), in: Rect3D(x: 0, y: 0, width: 200, height: 150)) }
        let outline = try render {
            $0.scaleBy(x: 1.0001, y: 1)
            $0.draw(FontFixtures.text("AIA", size: 60), in: Rect3D(x: 0, y: 0, width: 200, height: 150))
        }
        let a = S.count(bitmap) { $0.alpha > 127 }, b = S.count(outline) { $0.alpha > 127 }
        #expect(abs(a - b) <= max(4, a / 30))
    }

    @Test func `rotation draws outlines rotated the right way`() throws {
        let s = try render {
            $0.translateBy(x: 100, y: 0)
            $0.rotate(by: Angle2D(degrees: 90))
            $0.draw(FontFixtures.text("A"), in: Rect3D(x: 0, y: 0, width: 200, height: 150))
        }
        // The box (x 0…40, y 10…80) turns clockwise on a y-down surface: x' = 100 - y, y' = x.
        #expect(covered(s, x: 55, y: 20))
        #expect(!covered(s, x: 120, y: 20))
    }

    @Test func `glyphs crossing the surface edge are cropped`() throws {
        let s = try render(width: 30, height: 30) { $0.draw(FontFixtures.text("A"), in: Rect3D(x: -20, y: -40, width: 200, height: 150)) }
        #expect(covered(s, x: 5, y: 10))
    }

    @Test func `empty and invalid text records nothing`() {
        let list = GraphicsContext.record(size: Size3D(width: 10, height: 10)) {
            $0.draw(Text(verbatim: ""), at: Point3D(x: 0, y: 0))
            $0.draw(FontFixtures.text("A"), at: Point3D(x: .nan, y: 0))
            $0.draw(FontFixtures.text("A"), in: Rect3D(x: .infinity, y: 0, width: 10, height: 10))
        }
        #expect(list.items.isEmpty)
    }

    @Test func `drawing text records A text item with its frame`() throws {
        let list = GraphicsContext.record(size: Size3D(width: 300, height: 300)) {
            $0.draw(FontFixtures.text("A"), in: Rect3D(x: 10, y: 20, width: 200, height: 100))
        }
        let item = try #require(list.items.first)
        #expect(item.frame == Rect3D(x: 10, y: 20, width: 200, height: 120))
        guard case let .content(content) = item.value, case let .text(_, origin) = content.value else {
            Issue.record("expected a text item")
            return
        }
        #expect(origin == Point3D(x: 10, y: 20))
    }

    @Test func `alignment works inside the draw rect`() throws {
        var environment = EnvironmentValues()
        environment.multilineTextAlignment = .trailing
        let size = Size3D(width: 200, height: 150)
        let list = GraphicsContext.record(size: size, environment: environment) {
            $0.draw(FontFixtures.text("A"), in: Rect3D(x: 0, y: 0, width: 200, height: 150))
        }
        let s = try S.render(list, width: 200, height: 150)
        // The line is 70 wide, so it starts at 130.
        #expect(covered(s, x: 140, y: 40) && !covered(s, x: 20, y: 40))
    }

    @Test func `wrapped text draws on two lines`() throws {
        let s = try render(width: 200, height: 260) { $0.draw(FontFixtures.text("AA AA"), in: Rect3D(x: 0, y: 0, width: 165, height: 260)) }
        #expect(covered(s, x: 20, y: 40)) // first line, first glyph
        #expect(covered(s, x: 100, y: 40)) // first line, second glyph
        #expect(covered(s, x: 20, y: 160)) // second line: baseline at 200, box 130 ..< 200
        #expect(!covered(s, x: 20, y: 100))
    }

    // MARK: Orientation with a real font

    /// The apex of an "A" is in a lower row index than its base, because the surface is y-down.
    @Test func `apex of A real A is above its base`() throws {
        guard let url = FontLocator.systemFont(), let face = FontFace(contentsOf: url) else { return }
        let name = "OrientationSystemFont"
        FontLibrary.shared.register(face, as: name)
        let s = try render(width: 200, height: 200) {
            $0.draw(Text(verbatim: "A").font(.custom(name, size: 120)), in: Rect3D(x: 0, y: 0, width: 200, height: 200))
        }
        func extent(row: Int) -> Int? {
            let xs = (0 ..< 200).filter { covered(s, x: $0, y: row) }
            guard let first = xs.first, let last = xs.last else { return nil }
            return last - first
        }
        let rows = (0 ..< 200).filter { y in (0 ..< 200).contains { covered(s, x: $0, y: y) } }
        let apex = try #require(rows.first), base = try #require(rows.last)
        #expect(apex < base)
        let narrow = try #require(extent(row: apex + 4)), wide = try #require(extent(row: base - 2))
        #expect(narrow < wide)
    }
}
