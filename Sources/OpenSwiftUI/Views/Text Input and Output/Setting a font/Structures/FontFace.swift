//
// FontFace.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import Foundation
import OpenFreeType
import OpenHarfBuzz
import OpenSpatial
import Synchronization

/// The process-wide FreeType library.
enum FreeTypeLibrary {
    /// FreeType's library object is not safe for concurrent face creation, so every create and destroy takes this lock.
    static let lock = Mutex<Void>(())

    nonisolated(unsafe) static let handle: FT_Library? = {
        var library: FT_Library?
        return FT_Init_FreeType(&library) == 0 ? library : nil
    }()
}

/// A font file loaded in FreeType, with metrics in points.
///
/// A face is not thread-safe in FreeType, so every call takes the face's own lock.
final class FontFace : @unchecked Sendable {

    /// Distances of a face at some size, in points.
    struct Metrics : Equatable, Sendable {
        var unitsPerEm: Double
        /// Distance from the baseline to the top of the line. Positive.
        var ascender: Double
        /// Distance from the baseline to the bottom of the line. Negative.
        var descender: Double
        var lineGap: Double
        /// `ascender - descender + lineGap`.
        var lineHeight: Double
        var capHeight: Double?
        var xHeight: Double?
    }

    /// A number no other face has. Caches use it as a key.
    let identity: Int

    private static let counter = Atomic<Int>(0)

    private let lock = Mutex<Void>(())
    private let face: FT_Face
    private let storage: UnsafeMutablePointer<UInt8>
    private let storageCount: Int

    /// Loads a face from font file bytes. Returns `nil` for data FreeType cannot read.
    init?(data: Data, index: Int = 0) {
        guard !data.isEmpty, let library = FreeTypeLibrary.handle else { return nil }
        let copy = UnsafeMutablePointer<UInt8>.allocate(capacity: data.count)
        data.copyBytes(to: copy, count: data.count)
        var created: FT_Face?
        let status = FreeTypeLibrary.lock.withLock { _ in
            FT_New_Memory_Face(library, copy, FT_Long(data.count), FT_Long(index), &created)
        }
        guard status == 0, let created else {
            copy.deallocate()
            return nil
        }
        self.face = created
        self.storage = copy
        self.storageCount = data.count
        self.identity = Self.counter.add(1, ordering: .relaxed).newValue
    }

    /// Loads a face from a file.
    convenience init?(contentsOf url: URL, index: Int = 0) {
        guard let data = try? Data(contentsOf: url) else { return nil }
        self.init(data: data, index: index)
    }

    deinit {
        FreeTypeLibrary.lock.withLock { _ in _ = FT_Done_Face(face) }
        storage.deallocate()
    }

    // MARK: Metrics

    /// The face's design units per em.
    var unitsPerEm: Double { Double(face.pointee.units_per_EM) }

    /// Metrics at `pointSize`. FreeType gives them in font units; they are scaled here.
    func metrics(pointSize: Double) -> Metrics {
        lock.withLock { _ in
            let upm = max(1, Double(face.pointee.units_per_EM))
            let k = pointSize / upm
            let ascender = Double(face.pointee.ascender) * k
            let descender = Double(face.pointee.descender) * k
            let height = Double(face.pointee.height) * k
            let gap = max(0, height - (ascender - descender))
            var cap: Double?, x: Double?
            if let os2 = os2Heights {
                if let c = os2.capHeight { cap = Double(c) * k }
                if let h = os2.xHeight { x = Double(h) * k }
            }
            return Metrics(unitsPerEm: upm, ascender: ascender, descender: descender, lineGap: gap, lineHeight: ascender - descender + gap, capHeight: cap, xHeight: x)
        }
    }

    /// The cap and x heights from the OS/2 table, in font units. Present only in table version 2 and later.
    /// FreeType's umbrella header does not expose the sfnt API, so the table is read from the font bytes.
    private var os2Heights: (capHeight: Int?, xHeight: Int?)? {
        let bytes = UnsafeBufferPointer(start: storage, count: storageCount)
        func u16(_ o: Int) -> Int? { o >= 0 && o + 2 <= bytes.count ? Int(bytes[o]) << 8 | Int(bytes[o + 1]) : nil }
        func s16(_ o: Int) -> Int? { u16(o).map { $0 >= 0x8000 ? $0 - 0x10000 : $0 } }
        func u32(_ o: Int) -> Int? { guard let h = u16(o), let l = u16(o + 2) else { return nil }; return h << 16 | l }
        guard let count = u16(4) else { return nil }
        for i in 0..<count {
            let record = 12 + i * 16
            guard record + 16 <= bytes.count, bytes[record] == 0x4F, bytes[record + 1] == 0x53, bytes[record + 2] == 0x2F, bytes[record + 3] == 0x32,
                  let offset = u32(record + 8), let version = u16(offset), version >= 2,
                  let x = s16(offset + 86), let cap = s16(offset + 88) else { continue }
            return (cap != 0 ? cap : nil, x != 0 ? x : nil)
        }
        return nil
    }

    /// The glyph for a character, or 0 (the missing glyph).
    func glyphIndex(for scalar: Unicode.Scalar) -> UInt32 {
        lock.withLock { _ in UInt32(FT_Get_Char_Index(face, FT_ULong(scalar.value))) }
    }

    /// The number of glyphs in the face.
    var glyphCount: Int { Int(face.pointee.num_glyphs) }

    // MARK: Glyphs

    private func setPixelSize(_ pixelSize: Double) {
        _ = FT_Set_Char_Size(face, 0, FT_F26Dot6((pixelSize * 64).rounded()), 72, 72)
    }

    /// Renders a glyph at `pixelSize` pixels per em. The bitmap is copied, so it outlives the face's glyph slot.
    func rasterize(glyph index: UInt32, pixelSize: Double) -> Font.Glyph? {
        guard pixelSize.isFinite, pixelSize > 0 else { return nil }
        return lock.withLock { _ in
            setPixelSize(pixelSize)
            guard FT_Load_Glyph(face, FT_UInt(index), FT_Int32(FT_LOAD_NO_HINTING)) == 0,
                  let slot = face.pointee.glyph,
                  FT_Render_Glyph(slot, FT_RENDER_MODE_NORMAL) == 0 else { return nil }
            let bitmap = slot.pointee.bitmap
            let width = Int(bitmap.width), height = Int(bitmap.rows), pitch = Int(bitmap.pitch)
            var pixels = [UInt8](repeating: 0, count: width * height)
            if let buffer = bitmap.buffer, width > 0, height > 0 {
                for row in 0..<height {
                    let source = pitch >= 0 ? row : height - 1 - row
                    for column in 0..<width { pixels[row * width + column] = buffer[abs(pitch) * source + column] }
                }
            }
            return Font.Glyph(
                index: index,
                advance: Double(slot.pointee.advance.x) / 64,
                bearingX: Int(slot.pointee.bitmap_left),
                bearingY: Int(slot.pointee.bitmap_top),
                width: width, height: height, bitmap: pixels
            )
        }
    }

    /// The advance of a glyph, in points, from the font's own metrics (no rendering).
    func advance(of glyph: UInt32, pointSize: Double) -> Double {
        lock.withLock { _ in
            setPixelSize(pointSize)
            guard FT_Load_Glyph(face, FT_UInt(glyph), FT_Int32(FT_LOAD_NO_HINTING)) == 0, let slot = face.pointee.glyph else { return 0 }
            return Double(slot.pointee.advance.x) / 64
        }
    }

    // MARK: Outlines

    /// The outline of a glyph as a path in points, y-down, with the origin on the baseline.
    func outline(glyph index: UInt32, pointSize: Double) -> Path {
        guard pointSize.isFinite, pointSize > 0 else { return Path() }
        return lock.withLock { _ in
            setPixelSize(pointSize)
            guard FT_Load_Glyph(face, FT_UInt(index), FT_Int32(FT_LOAD_NO_HINTING)) == 0, let slot = face.pointee.glyph,
                  slot.pointee.format == FT_GLYPH_FORMAT_OUTLINE else { return Path() }
            let outline = slot.pointee.outline
            return Self.path(from: outline)
        }
    }

    /// Walks an outline: on-curve points are corners, off-curve points are quadratic controls (implied on-curve points between two of them), and third-order points come in pairs.
    private static func path(from outline: FT_Outline) -> Path {
        var path = Path()
        guard outline.n_contours > 0, outline.n_points > 0, let points = outline.points, let tags = outline.tags, let contours = outline.contours else { return path }
        func p(_ i: Int) -> Point3D { Point3D(x: Double(points[i].x) / 64, y: -Double(points[i].y) / 64) }
        func isOn(_ i: Int) -> Bool { tags[i] & 1 != 0 }
        func isCubic(_ i: Int) -> Bool { tags[i] & 2 != 0 }
        func mid(_ a: Point3D, _ b: Point3D) -> Point3D { Point3D(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2) }
        var first = 0
        for c in 0..<Int(outline.n_contours) {
            let last = Int(contours[c])
            defer { first = last + 1 }
            guard last >= first else { continue }
            let n = last - first + 1
            func at(_ k: Int) -> Int { first + ((k % n) + n) % n }
            // Start on an on-curve point, or on the midpoint of two off-curve ones.
            var start: Point3D
            var begin = 0
            if isOn(at(0)) { start = p(at(0)); begin = 1 }
            else if isOn(at(n - 1)) { start = p(at(n - 1)); begin = 0 }
            else { start = mid(p(at(0)), p(at(n - 1))); begin = 0 }
            let end = isOn(at(0)) ? n : (isOn(at(n - 1)) ? n - 1 : n)
            path.move(to: start)
            var k = begin
            while k < end {
                let i = at(k)
                if isOn(i) {
                    path.addLine(to: p(i)); k += 1
                } else if isCubic(i) {
                    path.addCurve(to: k + 2 < end ? p(at(k + 2)) : start, control1: p(i), control2: p(at(k + 1)))
                    k += 3
                } else {
                    let control = p(i)
                    if k + 1 < end, !isOn(at(k + 1)), !isCubic(at(k + 1)) {
                        path.addQuadCurve(to: mid(control, p(at(k + 1))), control: control); k += 1
                    } else {
                        path.addQuadCurve(to: k + 1 < end ? p(at(k + 1)) : start, control: control); k += 2
                    }
                }
            }
            path.closeSubpath()
        }
        return path
    }

    // MARK: Shaping

    /// One glyph chosen by HarfBuzz.
    struct ShapedGlyph : Equatable, Sendable {
        var glyph: UInt32
        /// The UTF-8 byte offset of the character this glyph starts at.
        var cluster: Int
        /// How far the pen moves, in pixels at the shaping size.
        var advance: Double
        var xOffset: Double
        var yOffset: Double
    }

    /// Shapes `text` left to right at `pixelSize` pixels per em. Positions are in pixels.
    func shape(_ text: String, pixelSize: Double) -> [ShapedGlyph] {
        guard !text.isEmpty, pixelSize.isFinite, pixelSize > 0 else { return [] }
        return lock.withLock { _ in
            setPixelSize(pixelSize)
            guard let font = hb_ft_font_create_referenced(face), let buffer = hb_buffer_create() else { return [] }
            defer { hb_buffer_destroy(buffer); hb_font_destroy(font) }
            hb_ft_font_set_load_flags(font, FT_Int32(FT_LOAD_NO_HINTING))
            hb_buffer_add_utf8(buffer, text, Int32(text.utf8.count), 0, Int32(text.utf8.count))
            hb_buffer_set_direction(buffer, HB_DIRECTION_LTR)
            hb_buffer_guess_segment_properties(buffer)
            hb_buffer_set_direction(buffer, HB_DIRECTION_LTR)
            hb_shape(font, buffer, nil, 0)
            var count: UInt32 = 0
            guard let infos = hb_buffer_get_glyph_infos(buffer, &count), let positions = hb_buffer_get_glyph_positions(buffer, &count) else { return [] }
            return (0..<Int(count)).map { i in
                ShapedGlyph(
                    glyph: infos[i].codepoint, cluster: Int(infos[i].cluster),
                    advance: Double(positions[i].x_advance) / 64,
                    xOffset: Double(positions[i].x_offset) / 64, yOffset: -Double(positions[i].y_offset) / 64
                )
            }
        }
    }
}
