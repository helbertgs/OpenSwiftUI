//
// GoldenImages.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import Testing

/// Reads and writes golden images: raw RGBA8 bytes, top row first.
///
/// Files live in `Tests/OpenSwiftUITests/Rendering/Golden/<platform>/<scene>.rgba`.
/// Set `OPENSWIFTUI_UPDATE_GOLDEN=1` to write them after an intended rendering change.
enum GoldenImages {
    /// The name of the golden folder for the current platform.
    static var platform: String {
        #if os(Windows)
        "windows"
        #elseif os(macOS)
        "macos"
        #else
        "linux"
        #endif
    }

    /// Whether `OPENSWIFTUI_UPDATE_GOLDEN=1` is set.
    static var isUpdating: Bool {
        ProcessInfo.processInfo.environment["OPENSWIFTUI_UPDATE_GOLDEN"] == "1"
    }

    /// The `Golden` folder, resolved from this file's location.
    static func root(filePath: String = #filePath) -> URL {
        URL(fileURLWithPath: filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Golden")
    }

    /// The folder with the goldens of one platform.
    static func directory(platform: String = GoldenImages.platform, root: URL = GoldenImages.root()) -> URL {
        root.appendingPathComponent(platform)
    }

    /// The outcome of a golden check.
    enum Outcome: Equatable {
        case matched
        case written
        case skipped(String)
        case mismatch(PixelComparisonReport)
    }

    /// Compares `pixels` with the stored golden, or writes it when updating.
    static func check(
        _ name: String, pixels: [UInt8], width: Int, height: Int, tolerance: Int = 0,
        platform: String = GoldenImages.platform, root: URL = GoldenImages.root(), update: Bool = GoldenImages.isUpdating
    ) throws -> Outcome {
        let folder = directory(platform: platform, root: root)
        let file = folder.appendingPathComponent("\(name).rgba")
        if update {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try Data(pixels).write(to: file, options: .atomic)
            return .written
        }
        guard FileManager.default.fileExists(atPath: folder.path) else {
            return .skipped("No golden folder for '\(platform)'. Set OPENSWIFTUI_UPDATE_GOLDEN=1 to create it.")
        }
        guard FileManager.default.fileExists(atPath: file.path) else {
            return .skipped("No golden '\(name).rgba'. Set OPENSWIFTUI_UPDATE_GOLDEN=1 to create it.")
        }
        let expected = [UInt8](try Data(contentsOf: file))
        let report = PixelComparison.compare(pixels, expected, width: width, height: height, tolerance: tolerance)
        return report.isMatch ? .matched : .mismatch(report)
    }

    /// Asserts that `pixels` match the golden called `name`; skips the test when no golden exists.
    static func assertMatchesGolden(
        _ name: String, pixels: [UInt8], width: Int, height: Int, tolerance: Int = 0,
        sourceLocation: SourceLocation = #_sourceLocation
    ) throws {
        let outcome = try check(name, pixels: pixels, width: width, height: height, tolerance: tolerance)
        switch outcome {
            case .matched, .written:
                break
            case .skipped(let message):
                try Test.cancel(Comment(rawValue: message), sourceLocation: sourceLocation)
            case .mismatch(let report):
                Issue.record("Golden '\(name)' differs: \(report)", sourceLocation: sourceLocation)
        }
    }
}
