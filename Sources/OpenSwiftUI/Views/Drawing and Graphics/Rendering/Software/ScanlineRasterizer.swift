//
// ScanlineRasterizer.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import Foundation
import OpenSpatial

enum ScanlineRasterizer {
    /// The number of subpixel samples taken along each pixel axis.
    private static let samplesPerAxis = 4

    /// One non-horizontal edge of a contour.
    private struct Edge {
        /// The smaller vertical coordinate of the edge's two ends.
        let topY: Double

        /// The larger vertical coordinate of the edge's two ends.
        let bottomY: Double

        /// The horizontal coordinate at the edge's first end.
        let startX: Double

        /// The vertical coordinate at the edge's first end.
        let startY: Double

        /// The horizontal distance from the first end to the second end.
        let deltaX: Double

        /// The vertical distance from the first end to the second end.
        let deltaY: Double

        /// The winding change contributed by crossing this edge: +1 when it goes down, -1 when it goes up.
        let direction: Int
    }

    /// A scanline intersection with its signed winding contribution.
    private struct Crossing {
        /// The horizontal coordinate of this intersection.
        let x: Double

        /// The winding change contributed by crossing this contour edge.
        let direction: Int
    }

    /// Produces coverage bytes only for the pixels of a region, packed row by row.
    /// - Parameters:
    ///   - polylines: The flattened contours to fill; each contour is closed implicitly.
    ///   - evenOdd: Whether the even-odd rule is used (otherwise non-zero) used to determine interior regions.
    ///   - region: The pixel rectangle to rasterize.
    /// - Returns: `region.width * region.height` coverage bytes.
    static func compactCoverage(
        for polylines: [PathFlattener.Polyline],
        evenOdd: Bool,
        region: Pixel.Region
    ) -> [UInt8] {
        let regionWidth = region.width
        let sampleCount = samplesPerAxis * samplesPerAxis
        var result = [UInt8](repeating: 0, count: regionWidth * region.height)
        var edges = makeEdges(from: polylines)
        guard edges.isEmpty == false else { return result }
        edges.sort { $0.topY < $1.topY }

        let offsets = (0..<samplesPerAxis).map { (Double($0) + 0.5) / Double(samplesPerAxis) }
        let firstSample = region.minX * samplesPerAxis
        let endSample = region.maxX * samplesPerAxis
        var partial = [Int](repeating: 0, count: regionWidth)
        var runs = [Int](repeating: 0, count: regionWidth + 1)
        var active: [Edge] = []
        var nextEdge = 0
        var crossings: [Crossing] = []

        for pixelY in region.minY..<region.maxY {
            for index in partial.indices { partial[index] = 0 }
            for index in runs.indices { runs[index] = 0 }

            for yOffset in offsets {
                let scanY = Double(pixelY) + yOffset
                while nextEdge < edges.count, edges[nextEdge].topY <= scanY {
                    active.append(edges[nextEdge])
                    nextEdge += 1
                }
                active.removeAll { $0.bottomY <= scanY }

                crossings.removeAll(keepingCapacity: true)
                for edge in active {
                    let fraction = (scanY - edge.startY) / edge.deltaY
                    let x = edge.startX + fraction * edge.deltaX
                    guard x.isFinite else { continue }
                    crossings.append(Crossing(x: x, direction: edge.direction))
                }
                crossings.sort { $0.x < $1.x }

                var windingNumber = 0
                var isInsideEvenOdd = false
                for index in crossings.indices {
                    windingNumber += crossings[index].direction
                    isInsideEvenOdd.toggle()
                    guard evenOdd ? isInsideEvenOdd : windingNumber != 0 else { continue }

                    let from = firstSampleIndex(atOrAfter: crossings[index].x, lowerBound: firstSample, upperBound: endSample)
                    let to = index + 1 < crossings.count
                        ? firstSampleIndex(atOrAfter: crossings[index + 1].x, lowerBound: firstSample, upperBound: endSample)
                        : endSample
                    guard from < to else { continue }
                    addSamples(from: from, to: to, firstSample: firstSample, partial: &partial, runs: &runs)
                }
            }

            var running = 0
            let rowStart = (pixelY - region.minY) * regionWidth
            for column in 0..<regionWidth {
                running += runs[column]
                let covered = partial[column] + running
                result[rowStart + column] = UInt8((covered * 255 + sampleCount / 2) / sampleCount)
            }
        }
        return result
    }

    /// Builds the edge table: every edge of every closed contour that is not horizontal and has finite ends.
    /// - Parameter polylines: The flattened contours.
    /// - Returns: The edges, in contour order.
    private static func makeEdges(from polylines: [PathFlattener.Polyline]) -> [Edge] {
        var edges: [Edge] = []
        for polyline in polylines where polyline.points.count > 1 {
            for index in polyline.points.indices {
                let start = polyline.points[index]
                let end = polyline.points[(index + 1) % polyline.points.count]
                guard start.x.isFinite, start.y.isFinite, end.x.isFinite, end.y.isFinite, start.y != end.y else { continue }
                edges.append(
                    Edge(
                        topY: min(start.y, end.y),
                        bottomY: max(start.y, end.y),
                        startX: start.x,
                        startY: start.y,
                        deltaX: end.x - start.x,
                        deltaY: end.y - start.y,
                        direction: start.y < end.y ? 1 : -1
                    )
                )
            }
        }
        return edges
    }

    /// The horizontal coordinate of a sample, computed exactly as the pixel column plus the offset inside the pixel.
    /// - Parameter index: The sample index, counting `samplesPerAxis` samples per pixel column.
    /// - Returns: The sample's horizontal coordinate.
    private static func sampleX(_ index: Int) -> Double {
        Double(index / samplesPerAxis) + (Double(index % samplesPerAxis) + 0.5) / Double(samplesPerAxis)
    }

    /// Finds the first sample whose coordinate is not less than a value.
    /// - Parameters:
    ///   - x: The horizontal coordinate to reach.
    ///   - lowerBound: The first sample index that is considered.
    ///   - upperBound: The sample index after the last one that is considered.
    /// - Returns: The sample index, or `upperBound` when every considered sample lies before `x`.
    private static func firstSampleIndex(atOrAfter x: Double, lowerBound: Int, upperBound: Int) -> Int {
        guard lowerBound < upperBound else { return upperBound }
        if sampleX(lowerBound) >= x { return lowerBound }
        if sampleX(upperBound - 1) < x { return upperBound }
        var index = Int(max(Double(lowerBound), min(Double(upperBound - 1), (x * Double(samplesPerAxis) - 0.5).rounded(.up))))
        while index > lowerBound, sampleX(index - 1) >= x { index -= 1 }
        while index < upperBound, sampleX(index) < x { index += 1 }
        return index
    }

    /// Adds the samples of one filled stretch to the pixels it covers.
    ///
    /// The first and last pixel of the stretch get their samples in `partial`; the pixels in between are complete
    /// and are recorded as a run, so the cost does not grow with the length of the stretch.
    /// - Parameters:
    ///   - from: The first sample of the stretch.
    ///   - to: The sample after the last one of the stretch.
    ///   - firstSample: The index of the first sample of the region.
    ///   - partial: The samples added to each pixel of the row one by one.
    ///   - runs: Differences of the full-pixel counts along the row.
    private static func addSamples(from: Int, to: Int, firstSample: Int, partial: inout [Int], runs: inout [Int]) {
        let firstPixel = from / samplesPerAxis
        let lastPixel = (to - 1) / samplesPerAxis
        let origin = firstSample / samplesPerAxis
        if firstPixel == lastPixel {
            partial[firstPixel - origin] += to - from
            return
        }
        partial[firstPixel - origin] += (firstPixel + 1) * samplesPerAxis - from
        partial[lastPixel - origin] += to - lastPixel * samplesPerAxis
        runs[firstPixel + 1 - origin] += samplesPerAxis
        runs[lastPixel - origin] -= samplesPerAxis
    }
}
