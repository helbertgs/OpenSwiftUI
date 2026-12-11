//
// PathFlattenerCacheTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@Suite("PathFlattenerCache")
struct PathFlattenerCacheTests {
    static func unique(_ seed: Double) -> Path {
        Path(ellipseIn: Rect3D(x: seed, y: seed * 0.5, width: 40.25, height: 20.75))
    }

    @Test func `repeated flattening hits the cache`() {
        let cache = PathFlattener.Cache()
        let path = Self.unique(1234.5)
        #expect(cache.hitCount(for: path) == nil)
        let first = cache.flatten(path)
        for _ in 0 ..< 99 {
            #expect(cache.flatten(path) == first)
        }
        #expect(cache.hitCount(for: path) == 99)
        #expect(cache.count == 1)
    }

    @Test func `mutating the path misses`() {
        let cache = PathFlattener.Cache()
        var path = Self.unique(1)
        _ = cache.flatten(path)
        let copy = path
        #expect(cache.hitCount(for: copy) == 0)
        path.addLine(to: Point3D(x: 100, y: 100))
        #expect(cache.hitCount(for: path) == nil)
        _ = cache.flatten(path)
        #expect(cache.count == 2)
    }

    @Test func `transform and tolerance are part of the key`() {
        let cache = PathFlattener.Cache()
        let path = Self.unique(2)
        let coarse = cache.flatten(path, tolerance: 2)
        let fine = cache.flatten(path, tolerance: 0.05)
        #expect(coarse != fine)
        _ = cache.flatten(path, transform: .scale(x: 2, y: 2), tolerance: 2)
        #expect(cache.count == 3)
        #expect(cache.flatten(path, tolerance: 2) == coarse)
    }

    @Test func `least recently used entry is evicted at the limit`() {
        let cache = PathFlattener.Cache(limit: 2)
        let a = Self.unique(1), b = Self.unique(2), c = Self.unique(3)
        _ = cache.flatten(a)
        _ = cache.flatten(b)
        _ = cache.flatten(a) // a is now more recent than b
        _ = cache.flatten(c)
        #expect(cache.count == 2)
        #expect(cache.hitCount(for: a) != nil)
        #expect(cache.hitCount(for: b) == nil)
        #expect(cache.hitCount(for: c) != nil)
    }

    @Test func `default limit is 256`() {
        let cache = PathFlattener.Cache()
        for i in 0 ..< 300 {
            _ = cache.flatten(Self.unique(Double(i)))
        }
        #expect(cache.count == 256)
    }

    @Test func `concurrent access from eight tasks`() async {
        let cache = PathFlattener.Cache(limit: 16)
        let paths = (0 ..< 32).map { Self.unique(Double($0)) }
        await withTaskGroup(of: Int.self) { group in
            for worker in 0 ..< 8 {
                group.addTask {
                    var total = 0
                    for round in 0 ..< 200 {
                        total += cache.flatten(paths[(worker + round) % paths.count]).count
                    }
                    return total
                }
            }
            var sum = 0
            for await value in group { sum += value }
            #expect(sum == 8 * 200)
        }
        #expect(cache.count <= 16)
    }
}
