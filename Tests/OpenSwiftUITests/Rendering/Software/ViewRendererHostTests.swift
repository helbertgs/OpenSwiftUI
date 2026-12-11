//
// ViewRendererHostTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@MainActor
@Suite("ViewRendererHost")
struct ViewRendererHostTests {
    /// The US-057 scene: a red rectangle `(1, 1, 2, 2)` on a 4×4 surface.
    static func scene() -> DisplayList {
        GraphicsContext.record(size: Size3D(width: 4, height: 4)) { context in
            context.fill(Path(Rect3D(x: 1, y: 1, width: 2, height: 2)), with: .color(.red))
        }
    }

    @Test func `an image host renders the scene through the protocol`() throws {
        let concrete = ImageRendererHost(size: Size3D(width: 4, height: 4))
        let host: any ViewRendererHost = concrete

        try host.render(Self.scene())

        let image = try #require(concrete.lastImage)
        let red = Pixel(red: 255, green: 59, blue: 48, alpha: 255)
        #expect(image.width == 4 && image.height == 4)
        #expect(image.pixels.chunks(of: 4).filter { Pixel(red: $0[0], green: $0[1], blue: $0[2], alpha: $0[3]) == red }.count == 4)
        #expect(image.pixel(x: 1, y: 1) == red)
        #expect(image.pixel(x: 0, y: 0)?.alpha == 0)
    }

    @Test func `the protocol sees the scale`() {
        let host: any ViewRendererHost = ImageRendererHost(size: Size3D(width: 4, height: 4), scale: 2)
        #expect(host.displayScale == 2)
        #expect(host.isRendering == false)
    }

    @Test func `a failed render throws and keeps no image`() {
        let concrete = ImageRendererHost(size: Size3D(width: 0, height: 4))
        let host: any ViewRendererHost = concrete

        #expect(throws: RenderingError.self) { try host.render(Self.scene()) }
        #expect(concrete.lastImage == nil)
        #expect(host.isRendering == false)
    }

    @Test func `frame rendering and invalidation are no ops until the view graph exists`() {
        let concrete = ImageRendererHost(size: Size3D(width: 4, height: 4))
        let host: any ViewRendererHost = concrete

        host.invalidate()
        host.render(interval: 0.016, updateDisplayList: true, targetTimestamp: nil)

        #expect(concrete.lastImage == nil)
    }
}

private extension [UInt8] {
    func chunks(of size: Int) -> [[UInt8]] {
        stride(from: 0, to: count, by: size).map { Array(self[$0 ..< Swift.min($0 + size, count)]) }
    }
}
