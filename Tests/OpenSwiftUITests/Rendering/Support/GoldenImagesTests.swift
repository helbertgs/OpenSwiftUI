//
// GoldenImagesTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import Testing

@Suite("GoldenImages")
struct GoldenImagesTests {
    static let pixels: [UInt8] = [
        255, 0, 0, 255, 0, 255, 0, 255,
        0, 0, 255, 255, 255, 255, 255, 255,
    ]

    func makeRoot() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("golden-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    @Test func `platform folder matches the operating system`() {
        #expect(["windows", "macos", "linux"].contains(GoldenImages.platform))
        #expect(GoldenImages.root().path.hasSuffix("Rendering/Golden"))
    }

    @Test func `round trips A two by two image`() throws {
        let root = try makeRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let written = try GoldenImages.check("quad", pixels: Self.pixels, width: 2, height: 2, platform: "test", root: root, update: true)
        #expect(written == .written)
        let file = root.appendingPathComponent("test/quad.rgba")
        #expect(try [UInt8](Data(contentsOf: file)) == Self.pixels)
        let matched = try GoldenImages.check("quad", pixels: Self.pixels, width: 2, height: 2, platform: "test", root: root, update: false)
        #expect(matched == .matched)
    }

    @Test func `detects A mismatch`() throws {
        let root = try makeRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        _ = try GoldenImages.check("quad", pixels: Self.pixels, width: 2, height: 2, platform: "test", root: root, update: true)
        var changed = Self.pixels
        changed[0] = 0
        let outcome = try GoldenImages.check("quad", pixels: changed, width: 2, height: 2, platform: "test", root: root, update: false)
        guard case let .mismatch(report) = outcome else {
            Issue.record("expected a mismatch, got \(outcome)")
            return
        }
        #expect(report.firstDifference?.x == 0 && report.firstDifference?.y == 0)
    }

    @Test func `missing folder or file is skipped with the variable name`() throws {
        let root = try makeRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        guard case let .skipped(noFolder) = try GoldenImages.check("quad", pixels: Self.pixels, width: 2, height: 2, platform: "none", root: root, update: false) else {
            Issue.record("expected skipped for a missing folder")
            return
        }
        #expect(noFolder.contains("OPENSWIFTUI_UPDATE_GOLDEN"))
        try FileManager.default.createDirectory(at: root.appendingPathComponent("test"), withIntermediateDirectories: true)
        guard case let .skipped(noFile) = try GoldenImages.check("quad", pixels: Self.pixels, width: 2, height: 2, platform: "test", root: root, update: false) else {
            Issue.record("expected skipped for a missing file")
            return
        }
        #expect(noFile.contains("OPENSWIFTUI_UPDATE_GOLDEN"))
    }

    @Test func `font is bundled`() throws {
        let url = try #require(Bundle.module.url(forResource: "tiny-test", withExtension: "ttf", subdirectory: "Resources/Fonts"))
        #expect(try Data(contentsOf: url).count == 388)
    }
}
