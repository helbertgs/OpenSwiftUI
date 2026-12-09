//
// FontLibrary.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import Foundation
import Synchronization

/// Finds the font file for a resolved font and keeps one loaded face per file.
final class FontLibrary : Sendable {

    private struct State {
        var registered: [String: FontFace] = [:]
        var loaded: [String: FontFace] = [:]
        var missing: Set<String> = []
    }

    /// The library every text draw uses.
    static let shared = FontLibrary()

    private let state = Mutex(State())

    init() {}

    /// Makes `face` the font called `name`. Registered fonts win over font files.
    func register(_ face: FontFace, as name: String) {
        state.withLock { $0.registered[name] = face }
    }

    /// Removes a registered font.
    func unregister(_ name: String) {
        state.withLock { _ = $0.registered.removeValue(forKey: name) }
    }

    /// The face for a font: a registered one, else a file found by name, else the system font.
    /// Weight, italic and design are not matched to other files: they all use the regular face.
    func face(for font: Font.Resolved, directories: [URL] = FontLocator.defaultSearchDirectories) -> FontFace? {
        if let face = state.withLock({ $0.registered[font.name] }) { return face }
        guard let url = FontLocator.locate(font, in: directories) else { return nil }
        return load(url)
    }

    /// The face stored in a font file, loaded once.
    func load(_ url: URL) -> FontFace? {
        let key = url.path
        let cached = state.withLock { state -> (FontFace?, Bool) in (state.loaded[key], state.missing.contains(key)) }
        if let face = cached.0 { return face }
        if cached.1 { return nil }
        let face = FontFace(contentsOf: url)
        state.withLock { state in
            if let face { state.loaded[key] = face } else { state.missing.insert(key) }
        }
        return face
    }
}

extension Font.TextStyle {

    /// The size, in points, of the style at the default content size.
    var defaultPointSize: Double {
        switch self {
        case .largeTitle: 34
        case .title: 28
        case .title2: 22
        case .title3: 20
        case .headline, .body: 17
        case .callout: 16
        case .subheadline: 15
        case .footnote: 13
        case .caption: 12
        case .caption2: 11
        @unknown default: 17
        }
    }
}
