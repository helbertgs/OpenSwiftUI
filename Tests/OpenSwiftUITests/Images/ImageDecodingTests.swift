//
// ImageDecodingTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import Foundation
@testable import OpenSwiftUI
import Testing

enum ImageFixtures {
    /// The folder of the committed test images.
    static var directory: URL {
        Bundle.module.resourceURL!.appendingPathComponent("Resources/Images")
    }

    static func data(_ name: String) throws -> Data {
        try Data(contentsOf: directory.appendingPathComponent(name))
    }

    static var bundle: Bundle { Bundle(url: directory)! }
}

@Suite("ImageDecoding")
struct ImageDecodingTests {
    @Test func `rgba is premultiplied and keeps its pixels`() throws {
        let image = try ImageDecoder.decode(ImageFixtures.data("rgba2x2.png"))
        #expect(image.width == 2 && image.height == 2 && image.pixelFormat == .rgba8Premultiplied)
        #expect(image.pixel(x: 0, y: 0) == .init(red: 255, green: 0, blue: 0, alpha: 255))
        // 50% alpha green: 255 * 128 / 255
        #expect(image.pixel(x: 1, y: 0) == .init(red: 0, green: 128, blue: 0, alpha: 128))
        #expect(image.pixel(x: 0, y: 1) == .init(red: 0, green: 0, blue: 255, alpha: 255))
        #expect(image.pixel(x: 1, y: 1) == .init(red: 0, green: 0, blue: 0, alpha: 0))
        #expect(!image.isOpaque)
    }

    @Test func `grayscale becomes gray 8`() throws {
        let image = try ImageDecoder.decode(ImageFixtures.data("gray2x1.png"))
        #expect(image.pixelFormat == .gray8 && image.pixels == [0, 255])
        #expect(image.isOpaque)
    }

    @Test func `gray with alpha is expanded to RGBA`() throws {
        let image = try ImageDecoder.decode(ImageFixtures.data("grayalpha1x1.png"))
        #expect(image.pixelFormat == .rgba8Premultiplied)
        let p = try #require(image.pixel(x: 0, y: 0))
        #expect(p.alpha == 128 && p.red == p.green && p.green == p.blue)
        #expect(abs(Int(p.red) - 100) <= 1) // 200 * 128 / 255
    }

    @Test func `rgb is opaque`() throws {
        let image = try ImageDecoder.decode(ImageFixtures.data("rgb2x1.png"))
        #expect(image.isOpaque)
        #expect(image.pixel(x: 1, y: 0) == .init(red: 0, green: 0, blue: 255, alpha: 255))
    }

    @Test func `jpeg decodes`() throws {
        let image = try ImageDecoder.decode(ImageFixtures.data("photo.jpg"))
        #expect(image.width == 8 && image.height == 8)
        let p = try #require(image.pixel(x: 4, y: 4))
        #expect(p.red > 240 && p.green < 20 && p.blue < 20)
    }

    @Test func `invalid data gives an empty image`() {
        for data in [Data(), Data([1, 2, 3]), Data(repeating: 0xFF, count: 64)] {
            let image = ImageDecoder.decode(data, scale: 2)
            #expect(image.isEmpty && image.width == 0 && image.scale == 2)
        }
    }

    @Test func `truncated PNG does not crash`() throws {
        let data = try ImageFixtures.data("rgba2x2.png").prefix(30)
        #expect(ImageDecoder.decode(Data(data)).isEmpty)
    }

    @Test func `data images resolve and keep their pixels`() throws {
        let image = try Image(ImageFixtures.data("red8.png"))
        let resolved = try #require(image.resolve(in: EnvironmentValues()))
        #expect(resolved.image.width == 8 && resolved.decorative)
        #expect(try resolved.image === #require(image.resolve(in: EnvironmentValues())).image) // decoded once
        #expect(Image(Data([0, 1, 2])).resolve(in: EnvironmentValues()) == nil)
    }
}
