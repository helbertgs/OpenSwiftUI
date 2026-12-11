//
// GraphicsContext+ResolvedText.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import OpenSpatial

public extension GraphicsContext {
    /// A text view resolved to a particular environment.
    ///
    /// You resolve a Text view in preparation for drawing it into a context, either manually by calling ``resolve(_:)`` or automatically when calling ``draw(_:in:)`` or ``draw(_:at:anchor:)``.
    /// The resolved text view takes into account environment values like the display resolution and current color scheme.
    struct ResolvedText: Equatable, Sendable {
        /// A run of text with the face that draws it.
        struct Part: Equatable, Sendable {
            var run: TextLayout.Run
            var style: Text.ResolvedRun
        }

        /// What a recorded draw needs to render the text without the environment.
        struct Recorded: Equatable, Sendable {
            var layout: TextLayout
            var shading: GraphicsContext.ResolvedShading
            /// The color of each part, where the text sets one.
            var partShadings: [GraphicsContext.ResolvedShading?]
        }

        // MARK: - Getting the text properties

        /// Gets the distance from the first line’s ascender to its baseline.
        ///
        /// - Parameter size: The size the text is laid out in.
        /// - Returns: The distance from the top of the first line to its baseline, in points.
        public func firstBaseline(in size: Size3D) -> Double {
            layout(width: Self.width(of: size)).firstBaseline
        }

        /// Gets the distance from the first line’s ascender to the last line’s baseline.
        ///
        /// - Parameter size: The size the text is laid out in.
        /// - Returns: The distance from the top of the first line to the baseline of the last, in points.
        public func lastBaseline(in size: Size3D) -> Double {
            layout(width: Self.width(of: size)).lastBaseline
        }

        /// Measures the size of the resolved text for a given area into which the text should be placed.
        ///
        /// - Parameter size: The area the text is placed in. An unbounded width does not wrap the text.
        /// - Returns: The size the text needs. Its width is at most the proposed width.
        public func measure(in size: Size3D) -> Size3D {
            layout(width: Self.width(of: size)).size
        }

        /// The shading to fill uncolored text regions with.
        ///
        /// This value defaults to the foreground shading.
        public var shading: GraphicsContext.Shading

        // MARK: - Layout

        var parts: [Part] = []
        var options = TextLayout.Options()

        /// Set on the copy that a draw records.
        var recorded: Recorded?

        /// Creates text with nothing in it.
        init(shading: GraphicsContext.Shading) {
            self.shading = shading
        }

        init(shading: GraphicsContext.Shading, runs: [Text.ResolvedRun], environment: EnvironmentValues) {
            self.shading = shading
            options = TextLayout.Options(
                alignment: environment.multilineTextAlignment, lineSpacing: environment.lineSpacing,
                lineLimit: environment.lineLimit, truncation: environment.truncationMode,
            )
            for run in runs {
                guard let face = FontLibrary.shared.face(for: run.font) else { continue }
                let layoutRun = TextLayout.Run(
                    text: run.text, face: face, pointSize: run.font.pointSize, kerning: run.kerning,
                    tracking: run.tracking,
                )
                parts.append(Part(run: layoutRun, style: run))
            }
        }

        /// Lays the text out in `width` points, or on as few lines as the text itself asks for when `width` is `nil`.
        func layout(width: Double?) -> TextLayout {
            var options = options
            options.width = width
            return TextLayout(runs: parts.map(\.run), options: options)
        }

        private static func width(of size: Size3D) -> Double? {
            size.width.isFinite && size.width >= 0 ? size.width : nil
        }
    }
}
