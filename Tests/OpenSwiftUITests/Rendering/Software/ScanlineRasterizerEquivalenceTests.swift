//
// ScanlineRasterizerEquivalenceTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import Testing
import OpenSpatial
@testable import OpenSwiftUI

struct ScanlineRasterizerEquivalenceTests {
    /// A small deterministic random number generator, so failures can be reproduced.
    private struct SeededGenerator: RandomNumberGenerator {
        /// The generator state.
        var state: UInt64

        /// Returns the next 64 random bits.
        mutating func next() -> UInt64 {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return state ^ (state >> 29)
        }
    }

    /// The region used by most tests.
    private static let region = Pixel.Region(minX: 0, minY: 0, maxX: 40, maxY: 30)

    /// Checks one set of contours against the reference for both fill rules.
    private func expectSameCoverage(
        _ polylines: [PathFlattener.Polyline],
        region: Pixel.Region = ScanlineRasterizerEquivalenceTests.region,
        sourceLocation: SourceLocation = #_sourceLocation
    ) {
        for rule in [false, true] {
            let expected = ReferenceScanlineRasterizer.compactCoverage(for: polylines, evenOdd: rule, region: region)
            let actual = ScanlineRasterizer.compactCoverage(for: polylines, evenOdd: rule, region: region)
            #expect(actual == expected, "rule \(rule)", sourceLocation: sourceLocation)
        }
    }

    /// Creates a closed polyline from coordinate pairs.
    private func polygon(_ coordinates: [(Double, Double)], isClosed: Bool = true) -> PathFlattener.Polyline {
        PathFlattener.Polyline(points: coordinates.map { Point3D(x: $0.0, y: $0.1) }, isClosed: isClosed)
    }

    /// Verifies random polygons with fractional and integral vertices, including ones on the sample lines.
    @Test(arguments: [1, 2, 3, 4, 5, 6, 7, 8])
    func randomPolygonsMatchTheReference(seed: UInt64) {
        var generator = SeededGenerator(state: seed &* 7919)
        for _ in 0..<10 {
            let count = Int.random(in: 3...12, using: &generator)
            let coordinates = (0..<count).map { _ -> (Double, Double) in
                let snap = Bool.random(using: &generator)
                let x = Double.random(in: -5...45, using: &generator)
                let y = Double.random(in: -5...35, using: &generator)
                return snap ? ((x * 8).rounded() / 8, (y * 8).rounded() / 8) : (x, y)
            }
            expectSameCoverage([polygon(coordinates)])
        }
    }

    /// Verifies horizontal edges, which never cross a sample line.
    @Test
    func horizontalEdgesMatchTheReference() {
        expectSameCoverage([polygon([(2, 3), (20, 3), (20, 12), (2, 12)])])
        expectSameCoverage([polygon([(2, 3.125), (20, 3.125), (20, 12.375), (2, 12.375)])])
    }

    /// Verifies vertices exactly on a sample line and on a pixel boundary.
    @Test
    func verticesOnSampleLinesMatchTheReference() {
        expectSameCoverage([polygon([(1.125, 2.125), (30.375, 5.625), (10, 20.875)])])
        expectSameCoverage([polygon([(0, 0), (40, 0), (40, 30), (0, 30)])])
        expectSameCoverage([polygon([(5, 4), (25, 4.125), (15, 24)])])
    }

    /// Verifies an open polyline is filled as if it were closed.
    @Test
    func openPathIsFilledAsClosed() {
        expectSameCoverage([polygon([(3, 3), (30, 8), (12, 25)], isClosed: false)])
    }

    /// Verifies a self-intersecting star gives different winding and even-odd results that both match.
    @Test
    func selfIntersectingStarMatchesTheReference() {
        let star = polygon([(20, 2), (32, 27), (4, 11), (36, 11), (8, 27)])
        expectSameCoverage([star])
        #expect(
            ScanlineRasterizer.compactCoverage(for: [star], evenOdd: false, region: Self.region)
                != ScanlineRasterizer.compactCoverage(for: [star], evenOdd: true, region: Self.region)
        )
    }

    /// Verifies several contours, including a hole, and contours with non-finite points.
    @Test
    func severalContoursAndNonFinitePointsMatchTheReference() {
        let outer = polygon([(2, 2), (36, 2), (36, 26), (2, 26)])
        let hole = polygon([(10, 8), (10, 20), (28, 20), (28, 8)])
        let broken = PathFlattener.Polyline(
            points: [Point3D(x: 5, y: 5), Point3D(x: .nan, y: 9), Point3D(x: 30, y: .infinity), Point3D(x: 8, y: 22)],
            isClosed: true
        )
        expectSameCoverage([outer, hole])
        expectSameCoverage([outer, broken])
        expectSameCoverage([])
    }

    /// Verifies a region that starts away from the origin and cuts the shape.
    @Test
    func partialRegionMatchesTheReference() {
        let shape = polygon([(0, 0), (39.5, 3.25), (35, 29), (4.75, 24.5)])
        expectSameCoverage([shape], region: Pixel.Region(minX: 7, minY: 5, maxX: 29, maxY: 22))
        expectSameCoverage([shape], region: Pixel.Region(minX: 30, minY: 0, maxX: 40, maxY: 30))
    }

    /// Verifies the coordinates far outside the region do not change the answer.
    @Test
    func hugeCoordinatesMatchTheReference() {
        expectSameCoverage([polygon([(-1e6, -1e6), (1e6, -5e5), (3e5, 1e6)])])
    }

    /// Verifies a flattened ellipse and a large polygon from the benchmark scenes.
    @Test
    func flattenedEllipseMatchesTheReference() {
        let ellipse = PathFlattener.flatten(Path(ellipseIn: Rect3D(x: 1.3, y: 2.7, width: 36.4, height: 24.9)))
        expectSameCoverage(ellipse)
    }
}
