//
// ImageDrawingInitTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import OpenSpatial
@testable import OpenSwiftUI
import Synchronization
import Testing

final class CallCounter: Sendable {
    private let storage = Mutex(0)
    func increment() { storage.withLock { $0 += 1 } }
    var value: Int { storage.withLock { $0 } }
}

@Suite("ImageDrawingInit")
struct ImageDrawingInitTests {
    static func redSquare(_ calls: CallCounter? = nil) -> Image {
        Image(size: Size3D(width: 4, height: 4)) { context in
            calls?.increment()
            context.fill(Path(Rect3D(x: 0, y: 0, width: 4, height: 4)), with: .color(.red))
        }
    }

    static func environment(scale: Double) -> EnvironmentValues {
        var env = EnvironmentValues()
        env.displayScale = scale
        return env
    }

    @Test func `fills every pixel at scale one`() throws {
        let resolved = try #require(Self.redSquare().resolve(in: Self.environment(scale: 1)))
        let image = resolved.image
        #expect(image.width == 4 && image.height == 4)
        var red = 0
        for y in 0 ..< 4 { for x in 0 ..< 4 where image.pixel(x: x, y: y) == SoftwareTestSupport.red { red += 1 } }
        #expect(red == 16)
    }

    @Test func `scale two gives sixty four pixels`() throws {
        let image = try #require(Self.redSquare().resolve(in: Self.environment(scale: 2))).image
        #expect(image.width == 8 && image.height == 8 && image.scale == 2)
        var red = 0
        for y in 0 ..< 8 { for x in 0 ..< 8 where image.pixel(x: x, y: y) == SoftwareTestSupport.red { red += 1 } }
        #expect(red == 64)
    }

    @Test func `the closure runs once per scale`() throws {
        let calls = CallCounter()
        let image = Self.redSquare(calls)
        let first = try #require(image.resolve(in: Self.environment(scale: 1)))
        let again = try #require(image.resolve(in: Self.environment(scale: 1)))
        #expect(calls.value == 1)
        #expect(first.image === again.image)
        _ = image.resolve(in: Self.environment(scale: 2))
        #expect(calls.value == 2)
    }

    @Test func `opaque images are opaque and labels are kept`() throws {
        let image = Image(size: Size3D(width: 2, height: 2), label: Text("dot"), opaque: true) { _ in }
        let resolved = try #require(image.resolve(in: Self.environment(scale: 1)))
        #expect(resolved.image.isOpaque)
        #expect(resolved.image.pixel(x: 0, y: 0)?.alpha == 255)
        #expect(resolved.label != nil && !resolved.decorative)
    }

    @Test func `bad sizes resolve to an empty image`() throws {
        let image = Image(size: Size3D(width: 0, height: 4)) { _ in }
        #expect(try #require(image.resolve(in: Self.environment(scale: 1))).image.isEmpty)
    }
}
