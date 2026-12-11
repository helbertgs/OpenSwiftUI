//
// NamedImageTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import Foundation
@testable import OpenSwiftUI
import Testing

@Suite("NamedImage")
struct NamedImageTests {
    @Test func `finds the image with or without an extension`() throws {
        NamedImageLoader.removeAll()
        for name in ["swatch", "swatch.png"] {
            let image = Image(name, bundle: ImageFixtures.bundle)
            let resolved = try #require(image.resolve(in: EnvironmentValues()), "\(name)")
            #expect(resolved.image.width == 2 && resolved.image.pixel(x: 0, y: 0) == .init(red: 255, green: 0, blue: 0, alpha: 255))
        }
    }

    @Test func `tries jpg after png`() throws {
        let resolved = try #require(Image("photo", bundle: ImageFixtures.bundle).resolve(in: EnvironmentValues()))
        #expect(resolved.image.width == 8)
    }

    @Test func `decoded images are cached`() throws {
        NamedImageLoader.removeAll()
        let a = try #require(Image("swatch", bundle: ImageFixtures.bundle).resolve(in: EnvironmentValues()))
        let b = try #require(Image("swatch", bundle: ImageFixtures.bundle).resolve(in: EnvironmentValues()))
        #expect(a.image === b.image)
    }

    @Test func `missing images resolve to nothing`() {
        #expect(Image("does-not-exist", bundle: ImageFixtures.bundle).resolve(in: EnvironmentValues()) == nil)
        #expect(Image(systemName: "star").resolve(in: EnvironmentValues()) == nil)
    }

    @Test func `the label of named images is kept`() throws {
        let image = Image("swatch", bundle: ImageFixtures.bundle, label: Text("red"))
        let resolved = try #require(image.resolve(in: EnvironmentValues()))
        #expect(resolved.label != nil && !resolved.decorative)
        let decorative = try #require(Image(decorative: "swatch", bundle: ImageFixtures.bundle).resolve(in: EnvironmentValues()))
        #expect(decorative.decorative)
    }

    @Test func `scale suffixes are read`() {
        #expect(NamedImageLoader.scale(of: URL(fileURLWithPath: "/a/b@2x.png")) == 2)
        #expect(NamedImageLoader.scale(of: URL(fileURLWithPath: "/a/b@3x.png")) == 3)
        #expect(NamedImageLoader.scale(of: URL(fileURLWithPath: "/a/b.png")) == 1)
    }
}
