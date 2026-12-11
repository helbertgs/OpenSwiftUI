//
// GraphicsImageTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@Suite("GraphicsImage")
struct GraphicsImageTests {
    static func image(_ w: Int = 2, _ h: Int = 2, alpha: UInt8 = 255) -> GraphicsImage {
        GraphicsImage(width: w, height: h, pixels: [UInt8](repeating: alpha, count: w * h * 4))
    }

    @Test func `identities are unique`() {
        let a = Self.image(), b = Self.image()
        #expect(a.identity != b.identity)
        #expect(a === a)
    }

    @Test func `opacity is detected from the pixels`() {
        #expect(Self.image(alpha: 255).isOpaque)
        #expect(!Self.image(alpha: 128).isOpaque)
        #expect(GraphicsImage(width: 1, height: 1, pixelFormat: .gray8, pixels: [3]).isOpaque)
        #expect(GraphicsImage(width: 1, height: 1, pixelFormat: .alpha8, pixels: [255]).isOpaque)
        #expect(!GraphicsImage(width: 1, height: 1, pixelFormat: .alpha8, pixels: [3]).isOpaque)
        #expect(GraphicsImage(width: 1, height: 1, pixels: [0, 0, 0, 0], isOpaque: true).isOpaque)
    }

    @Test func `pixels and size are readable`() {
        let image = GraphicsImage(width: 2, height: 1, scale: 2, pixels: [1, 2, 3, 4, 5, 6, 7, 8])
        #expect(image.pixel(x: 1, y: 0) == .init(red: 5, green: 6, blue: 7, alpha: 8))
        #expect(image.pixel(x: 2, y: 0) == nil)
        #expect(image.pointSize == Size3D(width: 1, height: 0.5))
        #expect(!image.isEmpty && GraphicsImage.empty().isEmpty)
    }

    @Test func `an image built from pixels resolves to the same instance`() throws {
        let pixels = Self.image()
        let image = Image(graphicsImage: pixels, label: Text("x"))
        let resolved = try #require(image.resolve(in: EnvironmentValues()))
        #expect(resolved.image === pixels)
        #expect(resolved.label != nil && !resolved.decorative)
    }

    @Test func `modifiers keep the same pixels`() throws {
        let pixels = Self.image()
        let image = Image(graphicsImage: pixels).resizable().interpolation(.high).antialiased(true).renderingMode(.template)
        #expect(try #require(image.resolve(in: EnvironmentValues())).image === pixels)
        let (leaf, modifiers) = image.unwrapped()
        #expect(modifiers.count == 4)
        #expect(leaf is Image.ImageProviderBox<Image.GraphicsImageProvider>)
    }

    @Test func `unresolvable images have no pixels`() {
        #expect(Image(systemName: "star").resolve(in: EnvironmentValues()) == nil)
    }
}
