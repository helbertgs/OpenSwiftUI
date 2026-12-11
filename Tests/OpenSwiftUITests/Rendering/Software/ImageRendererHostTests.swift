//
// ImageRendererHostTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@Suite("ImageRendererHost")
struct ImageRendererHostTests {
    typealias S = SoftwareTestSupport

    static func scene() -> DisplayList {
        GraphicsContext.record(size: Size3D(width: 16, height: 16)) { context in
            context.fill(Path(ellipseIn: Rect3D(x: 1, y: 1, width: 14, height: 14)), with: .color(.red))
            context.opacity = 0.5
            context.fill(Path(Rect3D(x: 4, y: 4, width: 8, height: 8)), with: .linearGradient(Gradient(colors: [.blue, .green]), startPoint: .zero, endPoint: Point3D(x: 16, y: 16)))
        }
    }

    @Test func `output is ceil of size times scale`() throws {
        let host = ImageRendererHost(size: Size3D(width: 3.2, height: 2), scale: 1.5)
        let image = try host.rasterize(DisplayList())
        #expect(image.width == 5 && image.height == 3 && image.scale == 1.5)
        #expect(image.pixels.allSatisfy { $0 == 0 })
    }

    @Test func `opaque hosts start from black`() throws {
        let image = try ImageRendererHost(size: Size3D(width: 2, height: 2), isOpaque: true).rasterize(DisplayList())
        #expect(image.isOpaque)
        #expect(image.pixel(x: 1, y: 1) == .init(red: 0, green: 0, blue: 0, alpha: 255))
        let clear = try ImageRendererHost(size: Size3D(width: 2, height: 2)).rasterize(DisplayList())
        #expect(try !clear.isOpaque && #require(clear.pixel(x: 0, y: 0)?.alpha) == 0)
    }

    @Test func `linear color modes still give non linear bytes`() throws {
        let list = GraphicsContext.record(size: Size3D(width: 1, height: 1)) { $0.fill(Path(Rect3D(x: 0, y: 0, width: 1, height: 1)), with: .color(.red)) }
        for mode in [ColorRenderingMode.nonLinear, .linear, .extendedLinear] {
            let image = try ImageRendererHost(size: Size3D(width: 1, height: 1), colorMode: mode).rasterize(list)
            #expect(image.pixel(x: 0, y: 0) == S.red)
        }
    }

    @Test func `invalid sizes throw`() {
        #expect(throws: RenderingError.self) { try ImageRendererHost(size: Size3D(width: 0, height: 4)).rasterize(DisplayList()) }
    }

    @Test func `parallel hosts produce identical bytes`() async throws {
        let list = Self.scene()
        let reference = try ImageRendererHost(size: Size3D(width: 16, height: 16), scale: 2).rasterize(list).pixels
        let results = try await withThrowingTaskGroup(of: [UInt8].self) { group in
            for _ in 0 ..< 8 {
                group.addTask { try ImageRendererHost(size: Size3D(width: 16, height: 16), scale: 2).rasterize(list).pixels }
            }
            var all: [[UInt8]] = []
            for try await bytes in group { all.append(bytes) }
            return all
        }
        #expect(results.count == 8)
        #expect(results.allSatisfy { $0 == reference })
    }
}
