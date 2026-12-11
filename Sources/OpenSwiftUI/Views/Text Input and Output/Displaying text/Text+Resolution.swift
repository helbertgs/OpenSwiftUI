//
// Text+Resolution.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import Foundation

extension Text {
    /// A stretch of text with every attribute settled.
    struct ResolvedRun: Equatable, Sendable {
        var text: String
        var font: Font.Resolved
        /// The color set on the text, or `nil` to use the shading of the resolved text.
        var color: Color?
        var kerning: Double = 0
        var tracking: Double = 0
        /// Moves the text up (positive) or down (negative), in points.
        var baselineOffset: Double = 0
        var underline = false
        var strikethrough = false
    }

    /// The attributes that flow from a text to what it contains.
    private struct Attributes {
        var font: Font?
        var weight: Font.Weight?
        var bold: Bool?
        var italic: Bool?
        var monospaced: Bool?
        var color: Color?
        var kerning = 0.0
        var tracking = 0.0
        var baseline = 0.0
        var underline = false
        var strikethrough = false

        mutating func apply(_ modifier: Text.Modifier) {
            switch modifier {
            case let .color(color): self.color = color
            case let .font(font): self.font = font
            case .italic: italic = true
            case let .weight(weight): self.weight = weight
            case let .kerning(value): kerning = value
            case let .tracking(value): tracking = value
            case let .baseline(value): baseline = value
            case .rounded: break
            case let .anyTextModifier(modifier): apply(modifier)
            }
        }

        mutating func apply(_ modifier: AnyTextModifier) {
            switch modifier {
            case let m as BoldTextModifier: bold = m.isActive
            case let m as ItalicTextModifier: italic = m.isActive
            case let m as MonospacedTextModifier: monospaced = m.isActive
            case let m as UnderlineTextModifier: underline = m.isActive
            case let m as StrikethroughTextModifier: strikethrough = m.isActive
            case let m as TextForegroundStyleModifier: color = m.style as? Color
            default: break // width, design and monospaced digits do not change which glyphs are drawn
            }
        }
    }

    /// The text without any styling, for the title and the accessibility label.
    func plainString(in environment: EnvironmentValues) -> String {
        switch storage {
        case let .verbatim(value):
            return value
        case let .anyTextStorage(storage):
            guard let localized = storage as? LocalizedTextStorage else { return "" }
            let key = localized.key.key
            return (localized.bundle ?? .main).localizedString(
                forKey: key, value: key, table: localized.tableName,
            )
        case let .concatenated(lhs, rhs):
            return lhs.plainString(in: environment) + rhs.plainString(in: environment)
        case .none:
            return ""
        }
    }

    /// The font used when nothing sets one: the system font at the body size.
    static let defaultFont = Font.system(size: Font.TextStyle.body.defaultPointSize)

    /// Splits the text into runs, each with the font and attributes that apply to it.
    ///
    /// Modifiers apply in the order they were added, and a modifier on a concatenation is a default for both halves:
    /// a half that sets the same attribute itself keeps its own value.
    func resolvedRuns(in environment: EnvironmentValues) -> [ResolvedRun] {
        var base = Attributes()
        base.font = environment.font
        var runs: [ResolvedRun] = []
        collectRuns(inherited: base, environment: environment, into: &runs)
        return runs
    }

    private func collectRuns(
        inherited: Attributes, environment: EnvironmentValues, into runs: inout [ResolvedRun],
    ) {
        var attributes = inherited
        for modifier in modifiers { attributes.apply(modifier) }
        if case let .concatenated(lhs, rhs) = storage {
            lhs.collectRuns(inherited: attributes, environment: environment, into: &runs)
            rhs.collectRuns(inherited: attributes, environment: environment, into: &runs)
            return
        }
        let string = plainString(in: environment)
        guard !string.isEmpty else { return }
        var font = (attributes.font ?? Text.defaultFont).provider.resolve(Font.Context())
        if let weight = attributes.weight { font.weight = weight }
        if let bold = attributes.bold { font.isBold = bold }
        if let italic = attributes.italic { font.isItalic = italic }
        if let monospaced = attributes.monospaced { font.isMonospaced = monospaced }
        runs.append(
            ResolvedRun(
                text: string, font: font, color: attributes.color, kerning: attributes.kerning,
                tracking: attributes.tracking,
                baselineOffset: attributes.baseline, underline: attributes.underline,
                strikethrough: attributes.strikethrough,
            ),
        )
    }
}
