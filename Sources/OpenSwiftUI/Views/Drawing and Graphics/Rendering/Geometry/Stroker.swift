//
// Stroker.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import OpenSpatial

/// Turns a path and a `StrokeStyle` into an outline that is filled with the non-zero rule.
///
/// The stroker works in user space. The outline is the union of simple pieces that all wind the same way:
/// one quad per segment, one piece per join, and one piece per cap. Overlaps are harmless under the non-zero rule.
enum Stroker {

    /// The default flattening tolerance, in user-space units.
    static let defaultTolerance = 0.25

    /// Returns the outline of stroking `path` with `style`.
    ///
    /// A line width of 0, or a negative or non-finite one, produces an empty outline.
    static func outline(of path: Path, style: StrokeStyle, tolerance: Double = defaultTolerance) -> Path {
        outline(of: PathFlattener.flatten(path, tolerance: tolerance), style: style)
    }

    /// Returns the outline of stroking already flattened polylines.
    static func outline(of polylines: [PathFlattener.Polyline], style: StrokeStyle) -> Path {
        var result = Path()
        guard style.lineWidth.isFinite, style.lineWidth > 0 else { return result }
        let halfWidth = style.lineWidth / 2
        let visible = isSolid(style) ? polylines : dashed(polylines, style: style)
        for polyline in visible {
            let points = cleaned(polyline.points, isClosed: polyline.isClosed)
            guard points.allSatisfy({ $0.x.isFinite && $0.y.isFinite }) else { continue }
            switch points.count {
                case 0:
                    continue
                case 1:
                    addDot(at: points[0], halfWidth: halfWidth, style: style, to: &result)
                default:
                    addStroke(of: points, isClosed: polyline.isClosed && points.count > 2, halfWidth: halfWidth, style: style, to: &result)
            }
        }
        return result
    }

    // MARK: - Pieces

    private static func addStroke(of points: [Point3D], isClosed: Bool, halfWidth: Double, style: StrokeStyle, to result: inout Path) {
        let segmentCount = isClosed ? points.count : points.count - 1
        var directions: [Point3D] = []
        for index in 0..<segmentCount {
            let a = points[index]
            let b = points[(index + 1) % points.count]
            let length = hypot(b.x - a.x, b.y - a.y)
            directions.append(Point3D(x: (b.x - a.x) / length, y: (b.y - a.y) / length))
        }
        for index in 0..<segmentCount {
            let a = points[index], b = points[(index + 1) % points.count]
            let n = normal(directions[index], halfWidth)
            addPolygon([offset(a, n, 1), offset(b, n, 1), offset(b, n, -1), offset(a, n, -1)], to: &result)
        }
        let joinCount = isClosed ? segmentCount : segmentCount - 1
        for index in 0..<joinCount {
            let incoming = directions[index]
            let outgoing = directions[(index + 1) % segmentCount]
            addJoin(at: points[(index + 1) % points.count], incoming: incoming, outgoing: outgoing, halfWidth: halfWidth, style: style, to: &result)
        }
        if !isClosed {
            addCap(at: points[0], direction: Point3D(x: -directions[0].x, y: -directions[0].y), halfWidth: halfWidth, style: style, to: &result)
            addCap(at: points[points.count - 1], direction: directions[segmentCount - 1], halfWidth: halfWidth, style: style, to: &result)
        }
    }

    private static func addJoin(at vertex: Point3D, incoming d0: Point3D, outgoing d1: Point3D, halfWidth: Double, style: StrokeStyle, to result: inout Path) {
        let cross = d0.x * d1.y - d0.y * d1.x
        let dot = d0.x * d1.x + d0.y * d1.y
        if abs(cross) < 1e-12 && dot > 0 { return } // collinear: the quads already meet
        if style.lineJoin == .round {
            addCircle(at: vertex, radius: halfWidth, to: &result)
            return
        }
        // The outer side of the turn: the normal on the side away from the turn.
        let side: Double = cross > 0 ? -1 : 1
        let n0 = normal(d0, halfWidth), n1 = normal(d1, halfWidth)
        let p0 = offset(vertex, n0, side)
        let p1 = offset(vertex, n1, side)
        if style.lineJoin == .miter, abs(cross) >= 1e-12 {
            let ratio = 1 / ((1 + dot) / 2).squareRoot()
            if ratio <= style.miterLimit {
                let k = 1 / (1 + dot)
                let tip = Point3D(x: vertex.x + side * (n0.x + n1.x) * k, y: vertex.y + side * (n0.y + n1.y) * k)
                addPolygon([vertex, p0, tip, p1], to: &result)
                return
            }
        }
        addPolygon([vertex, p0, p1], to: &result)
    }

    private static func addCap(at end: Point3D, direction d: Point3D, halfWidth: Double, style: StrokeStyle, to result: inout Path) {
        switch style.lineCap {
            case .butt:
                break
            case .round:
                addCircle(at: end, radius: halfWidth, to: &result)
            case .square:
                let n = normal(d, halfWidth)
                let tip = Point3D(x: end.x + d.x * halfWidth, y: end.y + d.y * halfWidth)
                addPolygon([offset(end, n, 1), offset(tip, n, 1), offset(tip, n, -1), offset(end, n, -1)], to: &result)
        }
    }

    private static func addDot(at point: Point3D, halfWidth: Double, style: StrokeStyle, to result: inout Path) {
        switch style.lineCap {
            case .butt:
                break
            case .round:
                addCircle(at: point, radius: halfWidth, to: &result)
            case .square:
                addPolygon([
                    Point3D(x: point.x - halfWidth, y: point.y - halfWidth), Point3D(x: point.x + halfWidth, y: point.y - halfWidth),
                    Point3D(x: point.x + halfWidth, y: point.y + halfWidth), Point3D(x: point.x - halfWidth, y: point.y + halfWidth),
                ], to: &result)
        }
    }

    private static func addCircle(at center: Point3D, radius: Double, to result: inout Path) {
        result.addEllipse(in: Rect3D(x: center.x - radius, y: center.y - radius, width: 2 * radius, height: 2 * radius))
    }

    /// Adds a closed polygon, reversed if needed so that every piece winds in the same direction.
    private static func addPolygon(_ points: [Point3D], to result: inout Path) {
        var area = 0.0
        for index in points.indices {
            let a = points[index], b = points[(index + 1) % points.count]
            area += a.x * b.y - b.x * a.y
        }
        guard area != 0 else { return }
        let ordered = area > 0 ? points : points.reversed()
        result.addLines(Array(ordered))
        result.closeSubpath()
    }

    private static func normal(_ direction: Point3D, _ halfWidth: Double) -> Point3D {
        Point3D(x: -direction.y * halfWidth, y: direction.x * halfWidth)
    }

    private static func offset(_ point: Point3D, _ normal: Point3D, _ side: Double) -> Point3D {
        Point3D(x: point.x + normal.x * side, y: point.y + normal.y * side)
    }

    /// Drops consecutive duplicates and, for a closed polyline, a repeated last point.
    private static func cleaned(_ points: [Point3D], isClosed: Bool) -> [Point3D] {
        var result: [Point3D] = []
        for point in points where result.last != point {
            result.append(point)
        }
        if isClosed, result.count > 1, result.first == result.last {
            result.removeLast()
        }
        return result
    }

    // MARK: - Dashes

    /// An empty pattern, an all-zero one, or one with a negative or non-finite length draws a solid line.
    private static func isSolid(_ style: StrokeStyle) -> Bool {
        guard !style.dash.isEmpty, style.dashPhase.isFinite else { return true }
        guard style.dash.allSatisfy({ $0.isFinite && $0 >= 0 }) else { return true }
        return style.dash.reduce(0, +) <= 0
    }

    private static func dashed(_ polylines: [PathFlattener.Polyline], style: StrokeStyle) -> [PathFlattener.Polyline] {
        var pattern = style.dash
        if !pattern.count.isMultiple(of: 2) {
            pattern.append(contentsOf: style.dash)
        }
        let patternLength = pattern.reduce(0, +)
        guard patternLength.isFinite else { return polylines }
        return polylines.flatMap { dashed($0, pattern: pattern, patternLength: patternLength, phase: style.dashPhase) }
    }

    private static func dashed(_ polyline: PathFlattener.Polyline, pattern: [Double], patternLength: Double, phase: Double) -> [PathFlattener.Polyline] {
        var path = cleaned(polyline.points, isClosed: polyline.isClosed)
        guard path.count > 1 else { return [] }
        if polyline.isClosed {
            path.append(path[0])
        }
        var index = 0
        var offset = phase.truncatingRemainder(dividingBy: patternLength)
        if offset < 0 { offset += patternLength }
        while offset >= pattern[index] {
            offset -= pattern[index]
            index = (index + 1) % pattern.count
        }
        var isPainted = index.isMultiple(of: 2)
        var remaining = pattern[index] - offset
        var dashes: [PathFlattener.Polyline] = []
        var current: [Point3D] = []

        for segment in 0..<(path.count - 1) {
            let start = path[segment], end = path[segment + 1]
            let length = hypot(end.x - start.x, end.y - start.y)
            guard length > Double.ulpOfOne else { continue }
            var progress = 0.0
            while progress < length {
                let step = min(remaining, length - progress)
                let from = interpolate(start, end, progress / length)
                let to = interpolate(start, end, (progress + step) / length)
                if isPainted {
                    if current.last != from { current.append(from) }
                    if current.last != to { current.append(to) }
                }
                progress += step
                remaining -= step
                if remaining <= Double.ulpOfOne * max(1, pattern[index]) {
                    if isPainted, current.count > 1 {
                        dashes.append(PathFlattener.Polyline(points: current, isClosed: false))
                    }
                    current.removeAll(keepingCapacity: true)
                    index = (index + 1) % pattern.count
                    isPainted = index.isMultiple(of: 2)
                    remaining = pattern[index]
                }
            }
        }
        if current.count > 1 {
            dashes.append(PathFlattener.Polyline(points: current, isClosed: false))
        }
        // A closed path that starts and ends inside a dash gets one wrapped dash.
        guard polyline.isClosed, let first = dashes.first, let last = dashes.last,
              first.points.first == path.first, last.points.last == path.first else {
            return dashes
        }
        if dashes.count == 1 {
            return [PathFlattener.Polyline(points: Array(first.points.dropLast()), isClosed: true)]
        }
        return [PathFlattener.Polyline(points: last.points + first.points.dropFirst(), isClosed: false)] + dashes.dropFirst().dropLast()
    }

    private static func interpolate(_ a: Point3D, _ b: Point3D, _ t: Double) -> Point3D {
        if t <= 0 { return a }
        if t >= 1 { return b }
        return Point3D(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
    }
}

// MARK: - Cache

extension Stroker {

    /// The key of a cached outline: the path's identity token, the stroke style and the flattening tolerance.
    struct CacheKey: Hashable, Sendable {
        let token: Int
        let style: StrokeStyle
        let tolerance: Double
    }

    /// A least-recently-used cache of stroke outlines, safe to share between threads.
    final class Cache: Sendable {
        private let storage: LRUCache<CacheKey, Path>

        /// Creates a cache that keeps at most `limit` outlines.
        init(limit: Int = 256) {
            storage = LRUCache(limit: limit)
        }

        /// The process-wide cache that `Path.strokedPath(_:)` and the renderers share.
        static let shared = Cache()

        /// The number of cached outlines.
        var count: Int { storage.count }

        /// How many times the entry for these inputs was reused, or `nil` if it is not cached.
        func hitCount(for path: Path, style: StrokeStyle, tolerance: Double = Stroker.defaultTolerance) -> Int? {
            storage.hitCount(for: CacheKey(token: path.token, style: style, tolerance: tolerance))
        }

        /// Returns the outline, computing it on a miss.
        func outline(of path: Path, style: StrokeStyle, tolerance: Double = Stroker.defaultTolerance) -> Path {
            let key = CacheKey(token: path.token, style: style, tolerance: tolerance)
            if let cached = storage.value(for: key) {
                return cached
            }
            let result = Stroker.outline(of: path, style: style, tolerance: tolerance)
            storage.store(result, for: key)
            return result
        }

        /// Drops every entry.
        func removeAll() {
            storage.removeAll()
        }
    }
}
