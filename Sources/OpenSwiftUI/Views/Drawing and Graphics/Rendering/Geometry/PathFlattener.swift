//
// PathFlattener.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

/// Converts curves into line segments, in device space, within a tolerance given in device pixels.
enum PathFlattener {

    /// One flattened subpath.
    struct Polyline: Equatable, Sendable {
        /// The vertices. A closed polyline does not repeat its first point at the end.
        var points: [Point3D]

        /// Whether the subpath was closed with `closeSubpath`.
        var isClosed: Bool
    }

    /// The default flattening tolerance: a quarter of a device pixel.
    static let defaultTolerance = 0.25

    /// Flattens `path` after applying `transform`. The result has one polyline per subpath.
    ///
    /// - Parameters:
    ///   - transform: Maps path coordinates to device space. Curves are flattened after the transform.
    ///   - tolerance: The largest distance, in device pixels, between a curve and its polyline.
    static func flatten(_ path: Path, transform: AffineTransform3D = .identity, tolerance: Double = defaultTolerance) -> [Polyline] {
        precondition(tolerance.isFinite && tolerance > 0, "Flattening tolerance must be finite and greater than zero.")
        var polylines: [Polyline] = []
        var points: [Point3D] = []
        var current = Point3D.zero
        let isIdentity = transform.isIdentity

        func map(_ point: Point3D) -> Point3D {
            isIdentity ? point : transform.apply(to: point)
        }

        func finish(closed: Bool) {
            if !points.isEmpty {
                polylines.append(Polyline(points: points, isClosed: closed))
            }
            points.removeAll(keepingCapacity: true)
        }

        var cursor = 0
        for kind in path.kinds {
            switch kind {
                case .move:
                    finish(closed: false)
                    current = map(path.points[cursor])
                    points = [current]
                case .line:
                    let end = map(path.points[cursor])
                    if points.isEmpty { points.append(current) }
                    points.append(end)
                    current = end
                case .quadCurve:
                    let control = map(path.points[cursor])
                    let end = map(path.points[cursor + 1])
                    if points.isEmpty { points.append(current) }
                    flattenQuadratic(current, control, end, tolerance: tolerance, depth: 0, into: &points)
                    current = end
                case .curve:
                    let c1 = map(path.points[cursor])
                    let c2 = map(path.points[cursor + 1])
                    let end = map(path.points[cursor + 2])
                    if points.isEmpty { points.append(current) }
                    flattenCubic(current, c1, c2, end, tolerance: tolerance, depth: 0, into: &points)
                    current = end
                case .close:
                    finish(closed: true)
            }
            cursor += kind.pointCount
        }
        finish(closed: false)
        return polylines
    }

    // MARK: - Subdivision

    private static func flattenQuadratic(_ start: Point3D, _ control: Point3D, _ end: Point3D, tolerance: Double, depth: Int, into points: inout [Point3D]) {
        guard depth < 16, distance(control, toSegmentFrom: start, to: end) > tolerance else {
            points.append(end)
            return
        }
        let startControl = midpoint(start, control)
        let controlEnd = midpoint(control, end)
        let split = midpoint(startControl, controlEnd)
        flattenQuadratic(start, startControl, split, tolerance: tolerance, depth: depth + 1, into: &points)
        flattenQuadratic(split, controlEnd, end, tolerance: tolerance, depth: depth + 1, into: &points)
    }

    private static func flattenCubic(_ start: Point3D, _ control1: Point3D, _ control2: Point3D, _ end: Point3D, tolerance: Double, depth: Int, into points: inout [Point3D]) {
        let flatness = max(
            distance(control1, toSegmentFrom: start, to: end),
            distance(control2, toSegmentFrom: start, to: end)
        )
        guard depth < 16, flatness > tolerance else {
            points.append(end)
            return
        }
        let a = midpoint(start, control1)
        let b = midpoint(control1, control2)
        let c = midpoint(control2, end)
        let d = midpoint(a, b)
        let e = midpoint(b, c)
        let split = midpoint(d, e)
        flattenCubic(start, a, d, split, tolerance: tolerance, depth: depth + 1, into: &points)
        flattenCubic(split, e, c, end, tolerance: tolerance, depth: depth + 1, into: &points)
    }

    private static func midpoint(_ a: Point3D, _ b: Point3D) -> Point3D {
        Point3D(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
    }

    private static func distance(_ point: Point3D, toSegmentFrom start: Point3D, to end: Point3D) -> Double {
        let dx = end.x - start.x
        let dy = end.y - start.y
        let lengthSquared = dx * dx + dy * dy
        guard lengthSquared > Double.ulpOfOne else {
            let px = point.x - start.x
            let py = point.y - start.y
            return (px * px + py * py).squareRoot()
        }
        let projection = ((point.x - start.x) * dx + (point.y - start.y) * dy) / lengthSquared
        let t = min(1, max(0, projection))
        let ex = point.x - (start.x + t * dx)
        let ey = point.y - (start.y + t * dy)
        return (ex * ex + ey * ey).squareRoot()
    }
}

// MARK: - Cache

extension PathFlattener {

    /// The key of a cached result: the path's identity token, the transform and the tolerance.
    struct CacheKey: Hashable, Sendable {
        let token: Int
        let transform: AffineTransform3D
        let tolerance: Double
    }

    /// A least-recently-used cache of flattened paths, safe to share between threads.
    final class Cache: Sendable {
        private let storage: LRUCache<CacheKey, [Polyline]>

        /// Creates a cache that keeps at most `limit` flattened paths.
        init(limit: Int = 256) {
            storage = LRUCache(limit: limit)
        }

        /// The process-wide cache that the renderers share.
        static let shared = Cache()

        /// The number of cached paths.
        var count: Int { storage.count }

        /// How many times the entry for these inputs was reused, or `nil` if it is not cached.
        func hitCount(for path: Path, transform: AffineTransform3D = .identity, tolerance: Double = PathFlattener.defaultTolerance) -> Int? {
            storage.hitCount(for: CacheKey(token: path.token, transform: transform, tolerance: tolerance))
        }

        /// Returns the flattened path, computing it on a miss.
        func flatten(_ path: Path, transform: AffineTransform3D = .identity, tolerance: Double = PathFlattener.defaultTolerance) -> [Polyline] {
            let key = CacheKey(token: path.token, transform: transform, tolerance: tolerance)
            if let cached = storage.value(for: key) {
                return cached
            }
            let result = PathFlattener.flatten(path, transform: transform, tolerance: tolerance)
            storage.store(result, for: key)
            return result
        }

        /// Drops every entry.
        func removeAll() {
            storage.removeAll()
        }
    }
}
