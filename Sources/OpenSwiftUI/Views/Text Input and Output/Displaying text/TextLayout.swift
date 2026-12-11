//
// TextLayout.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import Foundation

/// Breaks styled text into lines and places every glyph. All distances are in points, y grows downward.
struct TextLayout: Equatable, Sendable {
    /// A stretch of text in one font.
    struct Run: Equatable, @unchecked Sendable {
        static func == (lhs: Run, rhs: Run) -> Bool {
            lhs.text == rhs.text && lhs.face === rhs.face && lhs.pointSize == rhs.pointSize
                && lhs.kerning == rhs.kerning && lhs.tracking == rhs.tracking
        }

        var text: String
        var face: FontFace
        var pointSize: Double
        /// Extra space added to the advance of every glyph.
        var kerning: Double = 0
        /// Extra space added to the advance of every glyph except the last one of a line.
        var tracking: Double = 0
    }

    /// How the text is broken and placed.
    struct Options: Equatable, Sendable {
        /// The width lines may take. `nil` means no limit.
        var width: Double?
        var alignment: TextAlignment = .leading
        var lineSpacing: Double = 0
        var lineLimit: Int?
        var truncation: Text.TruncationMode = .tail
    }

    /// A glyph at its final place.
    struct PlacedGlyph: Equatable, Sendable {
        /// The index of the run the glyph came from.
        var run: Int
        var glyph: UInt32
        /// Pen position in the layout, in points. `y` is the baseline.
        var x: Double
        var y: Double
        var advance: Double
    }

    struct Line: Equatable, Sendable {
        var glyphs: [PlacedGlyph]
        /// Distance from the left edge of the layout to the start of the line.
        var x: Double
        /// Distance from the top of the layout to the line's baseline.
        var baseline: Double
        /// Distance from the top of the layout to the top of the line.
        var top: Double
        var width: Double
        var height: Double
        var ascent: Double
        var descent: Double
        /// Whether the line ends in a truncation ellipsis.
        var isTruncated: Bool
    }

    private(set) var lines: [Line] = []

    /// The width of the widest line, and the total height.
    private(set) var size = Size3D.zero

    /// The baseline of the first line, or 0 when there is no text.
    var firstBaseline: Double { lines.first?.baseline ?? 0 }

    /// The baseline of the last line, or 0 when there is no text.
    var lastBaseline: Double { lines.last?.baseline ?? 0 }

    // MARK: Building

    /// One glyph before it is placed.
    private struct Item {
        var run: Int
        var glyph: UInt32
        var advance: Double
        var tracking: Double
        var xOffset: Double
        var yOffset: Double
        var kind: Kind
        enum Kind { case glyph, space, newline }
    }

    private struct Piece {
        var items: [Item]
        var hardBreak: Bool
        /// The space that was dropped where this line wrapped.
        var joiner: Item?
    }

    init(runs: [Run], options: Options = Options()) {
        let items = Self.items(of: runs)
        let limit = options.width.map { max(0, $0) } ?? .infinity
        var pieces = Self.breakLines(items, width: limit)
        var truncated = Set<Int>()

        if let maximum = options.lineLimit, maximum > 0, pieces.count > maximum {
            // The last visible line takes the rest of its paragraph and is cut to fit.
            var rest = pieces[maximum - 1].items
            var index = maximum
            var ended = pieces[maximum - 1].hardBreak
            while !ended, index < pieces.count {
                if let joiner = pieces[index - 1].joiner { rest.append(joiner) }
                rest.append(contentsOf: pieces[index].items)
                ended = pieces[index].hardBreak
                index += 1
            }
            let tail = Self.truncate(rest, runs: runs, width: limit, mode: options.truncation)
            pieces = Array(pieces[0 ..< maximum])
            pieces[maximum - 1] = Piece(items: tail, hardBreak: true, joiner: nil)
            truncated.insert(maximum - 1)
        }

        // Place the lines.
        let metrics = runs.map { $0.face.metrics(pointSize: $0.pointSize) }
        let widest = pieces.map { Self.width(of: $0.items) }.max() ?? 0
        let container = limit.isFinite ? limit : widest
        var top = 0.0
        var placed: [Line] = []
        for (n, piece) in pieces.enumerated() {
            let used = Set(piece.items.map(\.run))
            // An empty line (a blank paragraph) uses the first run's metrics.
            let source = used.isEmpty ? (runs.isEmpty ? [] : [0]) : Array(used)
            let ascent = source.map { metrics[$0].ascender }.max() ?? 0
            let descent = source.map { -metrics[$0].descender }.max() ?? 0
            let height = source.map { metrics[$0].lineHeight }.max() ?? 0
            let lineWidth = Self.width(of: piece.items)
            let x: Double = switch options.alignment {
            case .leading: 0
            case .center: (container - lineWidth) / 2
            case .trailing: container - lineWidth
            }
            let baseline = top + ascent
            var pen = x
            var glyphs: [PlacedGlyph] = []
            for (i, item) in piece.items.enumerated() where item.kind != .newline {
                glyphs.append(
                    PlacedGlyph(
                        run: item.run, glyph: item.glyph, x: pen + item.xOffset, y: baseline + item.yOffset,
                        advance: item.advance,
                    ),
                )
                pen += item.advance + (i == piece.items.count - 1 ? 0 : item.tracking)
            }
            placed.append(
                Line(
                    glyphs: glyphs, x: x, baseline: baseline, top: top, width: lineWidth, height: height,
                    ascent: ascent, descent: descent, isTruncated: truncated.contains(n),
                ),
            )
            top += height + (n == pieces.count - 1 ? 0 : options.lineSpacing)
        }
        lines = placed
        size = Size3D(width: widest, height: top, depth: 0)
    }

    // MARK: Shaping

    private static func items(of runs: [Run]) -> [Item] {
        var result: [Item] = []
        for (index, run) in runs.enumerated() where !run.text.isEmpty {
            let shaped = run.face.shape(run.text, pixelSize: run.pointSize)
            let utf8 = Array(run.text.utf8)
            for glyph in shaped {
                let byte = glyph.cluster < utf8.count ? utf8[glyph.cluster] : 0
                let kind: Item.Kind =
                    (byte == 0x0A || byte == 0x0D)
                        ? .newline : (byte == 0x20 || byte == 0x09) ? .space : .glyph
                result.append(
                    Item(
                        run: index, glyph: glyph.glyph, advance: glyph.advance + run.kerning,
                        tracking: run.tracking,
                        xOffset: glyph.xOffset, yOffset: glyph.yOffset, kind: kind,
                    ),
                )
            }
        }
        return result
    }

    /// The width of a line: advances plus tracking, with no tracking after the last glyph.
    private static func width(of items: [Item]) -> Double {
        var total = 0.0
        for (i, item) in items.enumerated() where item.kind != .newline {
            total += item.advance
            if i != items.count - 1 { total += item.tracking }
        }
        return total
    }

    // MARK: Breaking

    private static func breakLines(_ items: [Item], width: Double) -> [Piece] {
        var pieces: [Piece] = []
        var line: [Item] = []
        var lineWidth = 0.0
        var spaces: [Item] = []
        var spacesWidth = 0.0
        var word: [Item] = []
        var wordWidth = 0.0
        let epsilon = 1e-9

        func advance(_ item: Item) -> Double { item.advance + item.tracking }

        func finish(hard: Bool, joiner: Item? = nil) {
            pieces.append(Piece(items: line, hardBreak: hard, joiner: joiner))
            line = []
            lineWidth = 0
            spaces = []
            spacesWidth = 0
        }

        func flushWord() {
            guard !word.isEmpty else { return }
            defer {
                word = []
                wordWidth = 0
            }
            if !line.isEmpty,
               lineWidth + spacesWidth + wordWidth - (word.last?.tracking ?? 0) > width + epsilon
            {
                finish(hard: false, joiner: spaces.first)
            }
            if line.isEmpty {
                spaces = []
                spacesWidth = 0
            }
            if wordWidth - (word.last?.tracking ?? 0) > width + epsilon, line.isEmpty {
                // The word alone is too wide: cut it where it stops fitting.
                var rest = word[...]
                while !rest.isEmpty {
                    var taken = 0
                    var used = 0.0
                    for item in rest {
                        if taken > 0, used + advance(item) > width + epsilon { break }
                        used += advance(item)
                        taken += 1
                    }
                    line.append(contentsOf: rest.prefix(taken))
                    lineWidth = used
                    rest = rest.dropFirst(taken)
                    if !rest.isEmpty { finish(hard: false) }
                }
                return
            }
            line.append(contentsOf: spaces)
            lineWidth += spacesWidth
            line.append(contentsOf: word)
            lineWidth += wordWidth
            spaces = []
            spacesWidth = 0
        }

        for item in items {
            switch item.kind {
            case .glyph:
                word.append(item)
                wordWidth += advance(item)
            case .space:
                flushWord()
                if !line.isEmpty {
                    spaces.append(item)
                    spacesWidth += advance(item)
                }
            case .newline:
                flushWord()
                finish(hard: true)
            }
        }
        flushWord()
        if !line.isEmpty { finish(hard: true) }
        return pieces
    }

    // MARK: Truncation

    private static func truncate(
        _ items: [Item], runs: [Run], width: Double, mode: Text.TruncationMode,
    ) -> [Item] {
        let visible = items.filter { $0.kind != .newline }
        guard let reference = visible.last?.run ?? items.last?.run, runs.indices.contains(reference)
        else { return visible }
        let ellipsis = Self.ellipsis(in: runs[reference], run: reference)
        let ellipsisWidth = ellipsis.reduce(0) { $0 + $1.advance + $1.tracking }
        guard width.isFinite else {
            return mode == .head ? ellipsis + visible : visible + ellipsis
        }
        let room = max(0, width - ellipsisWidth)

        func prefix(fitting room: Double) -> [Item] {
            var used = 0.0
            var result: [Item] = []
            for item in visible {
                if used + item.advance + item.tracking > room + 1e-9 { break }
                used += item.advance + item.tracking
                result.append(item)
            }
            while result.last?.kind == .space { result.removeLast() }
            return result
        }
        func suffix(fitting room: Double) -> [Item] {
            var used = 0.0
            var result: [Item] = []
            for item in visible.reversed() {
                if used + item.advance + item.tracking > room + 1e-9 { break }
                used += item.advance + item.tracking
                result.insert(item, at: 0)
            }
            while result.first?.kind == .space { result.removeFirst() }
            return result
        }
        switch mode {
        case .head: return ellipsis + suffix(fitting: room)
        case .middle:
            let front = prefix(fitting: room / 2)
            let back = suffix(fitting: room - front.reduce(0) { $0 + $1.advance + $1.tracking })
            return front + ellipsis + back
        default: return prefix(fitting: room) + ellipsis
        }
    }

    private static func ellipsis(in run: Run, run index: Int) -> [Item] {
        var glyphs = run.face.shape("\u{2026}", pixelSize: run.pointSize)
        if glyphs.count != 1 || glyphs[0].glyph == 0 {
            let dots = run.face.shape("...", pixelSize: run.pointSize)
            if dots.allSatisfy({ $0.glyph != 0 }) { glyphs = dots }
        }
        return glyphs.map {
            Item(
                run: index, glyph: $0.glyph, advance: $0.advance + run.kerning, tracking: run.tracking,
                xOffset: $0.xOffset, yOffset: $0.yOffset, kind: .glyph,
            )
        }
    }
}
