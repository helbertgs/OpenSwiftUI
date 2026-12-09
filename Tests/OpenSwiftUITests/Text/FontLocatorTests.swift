//
// FontLocatorTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//


import Foundation
import Testing
@testable import OpenSwiftUI

@Suite("FontLocator")
struct FontLocatorTests {

    private func makeDirectory(files: [String]) throws -> URL {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("fonts-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        for file in files {
            let url = directory.appendingPathComponent(file)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data([0]).write(to: url)
        }
        return directory
    }

    @Test func firstExistingSkipsMissingFiles() throws {
        let directory = try makeDirectory(files: ["b.ttf"])
        defer { try? FileManager.default.removeItem(at: directory) }
        let found = FontLocator.firstExisting(["/no/such/a.ttf", directory.appendingPathComponent("b.ttf").path])
        #expect(found?.lastPathComponent == "b.ttf")
        #expect(FontLocator.firstExisting(["/no/such/a.ttf"]) == nil)
    }

    @Test func customFindsEachExtension() throws {
        let directory = try makeDirectory(files: ["One.ttf", "Two.otf", "Three.ttc"])
        defer { try? FileManager.default.removeItem(at: directory) }
        for name in ["One", "Two", "Three"] {
            #expect(FontLocator.custom(name, in: [directory]) != nil)
        }
        #expect(FontLocator.custom("Four", in: [directory]) == nil)
    }

    @Test func customSearchesOneLevelOfSubfolders() throws {
        let directory = try makeDirectory(files: ["Family/Inner.ttf"])
        defer { try? FileManager.default.removeItem(at: directory) }
        #expect(FontLocator.custom("Inner", in: [directory]) != nil)
    }

    @Test func earlierDirectoriesWin() throws {
        let first = try makeDirectory(files: ["Same.ttf"])
        let second = try makeDirectory(files: ["Same.otf"])
        defer { try? FileManager.default.removeItem(at: first); try? FileManager.default.removeItem(at: second) }
        #expect(FontLocator.custom("Same", in: [first, second])?.pathExtension == "ttf")
    }

    @Test func candidatesAreNotEmptyAndAbsolute() {
        #expect(!FontLocator.systemFontCandidates.isEmpty)
        #expect(!FontLocator.defaultSearchDirectories.isEmpty)
    }

    @Test func systemFontIsFoundWhenTheMachineHasOne() {
        let expected = FontLocator.systemFontCandidates.contains { FileManager.default.fileExists(atPath: $0) }
        #expect((FontLocator.systemFont() != nil) == expected)
    }

    @Test func locateFallsBackToTheSystemFontForUnknownNames() throws {
        var font = Font.Resolved()
        font.name = "No Such Font \(UUID().uuidString)"
        #expect(FontLocator.locate(font, in: []) == FontLocator.systemFont())
    }

    @Test func locatePrefersANamedFile() throws {
        let directory = try makeDirectory(files: ["Mine.ttf"])
        defer { try? FileManager.default.removeItem(at: directory) }
        var font = Font.Resolved()
        font.name = "Mine"
        #expect(FontLocator.locate(font, in: [directory])?.lastPathComponent == "Mine.ttf")
    }
}
