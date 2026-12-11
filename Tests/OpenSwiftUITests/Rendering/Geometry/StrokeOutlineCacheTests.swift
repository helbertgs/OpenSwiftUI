//
// StrokeOutlineCacheTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@MainActor @Suite("StrokeOutlineCache")
struct StrokeOutlineCacheTests {
    static func unique(_ seed: Double) -> Path {
        var path = Path()
        path.move(to: Point3D(x: seed, y: 0))
        path.addLine(to: Point3D(x: seed + 10, y: 5))
        return path
    }

    @Test func `repeated strokes hit the cache`() {
        let cache = Stroker.Cache()
        let path = Self.unique(1.5)
        let style = StrokeStyle(lineWidth: 3)
        #expect(cache.hitCount(for: path, style: style) == nil)
        let first = cache.outline(of: path, style: style)
        for _ in 0 ..< 49 {
            #expect(cache.outline(of: path, style: style) == first)
        }
        #expect(cache.hitCount(for: path, style: style) == 49)
    }

    @Test func `style is part of the key`() {
        let cache = Stroker.Cache()
        let path = Self.unique(2)
        let thin = cache.outline(of: path, style: StrokeStyle(lineWidth: 1))
        let thick = cache.outline(of: path, style: StrokeStyle(lineWidth: 8))
        #expect(thin != thick)
        #expect(cache.count == 2)
    }

    @Test func `mutation misses`() {
        let cache = Stroker.Cache()
        var path = Self.unique(3)
        let style = StrokeStyle()
        _ = cache.outline(of: path, style: style)
        path.addLine(to: Point3D(x: 50, y: 50))
        #expect(cache.hitCount(for: path, style: style) == nil)
    }

    @Test func `least recently used entry is evicted`() {
        let cache = Stroker.Cache(limit: 2)
        let style = StrokeStyle()
        let a = Self.unique(1), b = Self.unique(2), c = Self.unique(3)
        _ = cache.outline(of: a, style: style)
        _ = cache.outline(of: b, style: style)
        _ = cache.outline(of: a, style: style)
        _ = cache.outline(of: c, style: style)
        #expect(cache.hitCount(for: a, style: style) != nil)
        #expect(cache.hitCount(for: b, style: style) == nil)
        #expect(cache.count == 2)
    }

    @Test func `concurrent access`() async {
        let cache = Stroker.Cache(limit: 8)
        let paths = (0 ..< 16).map { Self.unique(Double($0)) }
        await withTaskGroup(of: Void.self) { group in
            for worker in 0 ..< 8 {
                group.addTask {
                    for round in 0 ..< 100 {
                        _ = cache.outline(of: paths[(worker + round) % paths.count], style: StrokeStyle(lineWidth: 2))
                    }
                }
            }
        }
        #expect(cache.count <= 8)
    }

    @Test func `stroked path uses the stroker`() {
        let path = Self.unique(0)
        let style = StrokeStyle(lineWidth: 2)
        #expect(path.strokedPath(style) == Stroker.outline(of: path, style: style))
        #expect(path.strokedPath(StrokeStyle(lineWidth: 0)).isEmpty)
    }

    @Test func `stroked shape returns the outline`() {
        let shape = _StrokedShape(shape: Rectangle(), style: StrokeStyle(lineWidth: 4))
        let rect = Rect3D(x: 0, y: 0, width: 100, height: 50)
        let path = shape.path(in: rect)
        #expect(path == Rectangle().path(in: rect).strokedPath(StrokeStyle(lineWidth: 4)))
        #expect(!path.contains(Point3D(x: 50, y: 25)))
        #expect(path.contains(Point3D(x: 50, y: 1)))
    }
}
