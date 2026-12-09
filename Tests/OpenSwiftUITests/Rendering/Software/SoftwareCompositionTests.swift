//
// SoftwareCompositionTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import OpenSpatial
import Testing
@testable import OpenSwiftUI

@Suite("Software.Composition")
struct SoftwareCompositionTests {
    @Test func everyByteRoundTripsThroughTheTables() {
        for byte in 0...255 {
            let linear = Software.Composition.decodeTable[byte]
            #expect(Software.Composition.byte(Software.Composition.encode(linear)) == UInt8(byte))
        }
        #expect(Software.Composition.encodeTable.count == 4097)
        #expect(Software.Composition.decodeTable.count == 256)
    }

    @Test func halfCoverageOfWhiteOverBlackStoresEncodedHalf() throws {
        var surface = try #require(Pixel.Surface(width: 1, height: 1))
        surface.setPixel(.init(red: 0, green: 0, blue: 0, alpha: 255), x: 0, y: 0)
        Software.Composition.composite(source: Color.Resolved(red: 1, green: 1, blue: 1), coverage: 128, into: &surface, x: 0, y: 0)
        let expected = Software.Composition.byte(SRGBTransfer.encode(128.0 / 255))
        let pixel = try #require(surface.pixel(x: 0, y: 0))
        #expect(pixel.red == expected && pixel.green == expected && pixel.blue == expected && pixel.alpha == 255)
    }

    @Test func opaqueSourceAtFullCoverageReplaces() throws {
        var surface = try #require(Pixel.Surface(width: 1, height: 1))
        Software.Composition.composite(source: Color.red.resolve(in: EnvironmentValues()), coverage: 255, into: &surface, x: 0, y: 0)
        #expect(surface.pixel(x: 0, y: 0) == .init(red: 255, green: 59, blue: 48, alpha: 255))
    }

    @Test func zeroCoverageAndOutOfRangeDoNothing() throws {
        var surface = try #require(Pixel.Surface(width: 1, height: 1))
        Software.Composition.composite(source: Color.Resolved(red: 1, green: 0, blue: 0), coverage: 0, into: &surface, x: 0, y: 0)
        Software.Composition.composite(source: Color.Resolved(red: 1, green: 0, blue: 0), coverage: 255, into: &surface, x: 4, y: 4)
        #expect(surface.bytes == [0, 0, 0, 0])
    }

    @Test func translucentSourceStoresPremultipliedBytes() throws {
        var surface = try #require(Pixel.Surface(width: 1, height: 1))
        Software.Composition.composite(source: Color.Resolved(red: 1, green: 1, blue: 1, opacity: 0.5), coverage: 255, into: &surface, x: 0, y: 0)
        let pixel = try #require(surface.pixel(x: 0, y: 0))
        #expect(pixel.alpha == 128)
        #expect(abs(Int(pixel.red) - 128) <= 1) // white premultiplied by 0.5 in sRGB
    }
}
