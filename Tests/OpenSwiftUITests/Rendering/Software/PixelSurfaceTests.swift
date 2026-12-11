//
// PixelSurfaceTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@Suite("Pixel.Surface")
struct PixelSurfaceTests {
    @Test func `rejects bad sizes`() {
        #expect(Pixel.Surface(width: 0, height: 1) == nil)
        #expect(Pixel.Surface(width: 1, height: -1) == nil)
        #expect(Pixel.Surface(width: Int.max, height: 2) == nil)
    }

    @Test(arguments: [(Pixel.Format.rgba8Premultiplied, 4), (.gray8, 1), (.alpha8, 1)])
    func `bytes per pixel`(format: Pixel.Format, size: Int) throws {
        let surface = try #require(Pixel.Surface(width: 3, height: 2, format: format))
        #expect(surface.bytesPerRow == 3 * size)
        #expect(surface.bytes.count == 3 * 2 * size)
        #expect(format.bytesPerPixel == size)
    }

    @Test func `pixel zero zero is the first four bytes`() throws {
        var surface = try #require(Pixel.Surface(width: 2, height: 2))
        surface.setPixel(.init(red: 1, green: 2, blue: 3, alpha: 4), x: 0, y: 0)
        surface.setPixel(.init(red: 9, green: 8, blue: 7, alpha: 6), x: 0, y: 1)
        #expect(Array(surface.bytes[0 ..< 4]) == [1, 2, 3, 4])
        #expect(Array(surface.bytes[8 ..< 12]) == [9, 8, 7, 6]) // row 1 starts after one row
        #expect(BitmapRowOrder.storageRow(forDeviceRow: 1, height: 2) == 1)
    }

    @Test func `out of range access is safe`() throws {
        var surface = try #require(Pixel.Surface(width: 2, height: 2))
        #expect(surface.pixel(x: 2, y: 0) == nil)
        #expect(surface.pixel(x: 0, y: -1) == nil)
        let stored = surface.setPixel(.init(red: 1, green: 1, blue: 1, alpha: 1), x: 5, y: 5)
        #expect(!stored)
    }

    @Test func `gray and alpha surfaces`() throws {
        var gray = try #require(Pixel.Surface(width: 1, height: 1, format: .gray8))
        gray.setPixel(.init(red: 77, green: 0, blue: 0, alpha: 3), x: 0, y: 0)
        #expect(gray.pixel(x: 0, y: 0) == .init(red: 77, green: 77, blue: 77, alpha: 255))
        var alpha = try #require(Pixel.Surface(width: 1, height: 1, format: .alpha8))
        alpha.setPixel(.init(red: 5, green: 5, blue: 5, alpha: 200), x: 0, y: 0)
        #expect(alpha.pixel(x: 0, y: 0) == .init(red: 0, green: 0, blue: 0, alpha: 200))
        #expect(!Pixel.Format.gray8.storesAlpha && Pixel.Format.alpha8.storesAlpha)
        #expect(Pixel.Format.gray8.storesColor && !Pixel.Format.alpha8.storesColor)
    }

    @Test func `clear zeroes everything`() throws {
        var surface = try #require(Pixel.Surface(width: 2, height: 1))
        surface.setPixel(.init(red: 1, green: 1, blue: 1, alpha: 1), x: 1, y: 0)
        surface.clear()
        #expect(surface.bytes.allSatisfy { $0 == 0 })
        #expect(surface.region == Pixel.Region(minX: 0, minY: 0, maxX: 2, maxY: 1))
    }

    @Test func `regions intersect`() {
        let a = Pixel.Region(minX: 0, minY: 0, maxX: 10, maxY: 10)
        let b = Pixel.Region(minX: 5, minY: 8, maxX: 20, maxY: 20)
        #expect(a.intersection(b) == Pixel.Region(minX: 5, minY: 8, maxX: 10, maxY: 10))
        #expect(a.intersection(Pixel.Region(minX: 10, minY: 0, maxX: 12, maxY: 5)) == nil)
    }
}
