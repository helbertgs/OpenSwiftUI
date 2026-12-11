//
// ReferenceScanlineRasterizer.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import Foundation
@testable import OpenSwiftUI

enum ReferenceScanlineRasterizer {
    /// The number of subpixel samples taken along each pixel axis.
    private static let samplesPerAxis = 4

    /// A scanline intersection with its signed winding contribution.
    private struct Crossing {
        let x: Double
        let direction: Int
    }

    /// Produces coverage bytes only for the pixels of a region, packed row by row.
    static func compactCoverage(for polylines: [PathFlattener.Polyline], evenOdd: Bool, region: Pixel.Region) -> [UInt8] {
        let regionWidth = region.width
        var sampleCoverage = [UInt8](repeating: 0, count: regionWidth * region.height)
        let sampleOffsets = (0 ..< samplesPerAxis).map { (Double($0) + 0.5) / Double(samplesPerAxis) }

        for pixelY in region.minY ..< region.maxY {
            let rowStart = (pixelY - region.minY) * regionWidth
            for yOffset in sampleOffsets {
                let scanY = Double(pixelY) + yOffset
                let crossings = intersections(on: scanY, in: polylines)
                var crossingIndex = 0
                var windingNumber = 0
                var isInsideEvenOdd = false

                for pixelX in region.minX ..< region.maxX {
                    for xOffset in sampleOffsets {
                        let sampleX = Double(pixelX) + xOffset
                        while crossingIndex < crossings.count, crossings[crossingIndex].x <= sampleX {
                            windingNumber += crossings[crossingIndex].direction
                            isInsideEvenOdd.toggle()
                            crossingIndex += 1
                        }

                        let isInside = evenOdd ? isInsideEvenOdd : windingNumber != 0
                        if isInside {
                            sampleCoverage[rowStart + pixelX - region.minX] += 1
                        }
                    }
                }
            }
        }

        let sampleCount = samplesPerAxis * samplesPerAxis
        for index in sampleCoverage.indices {
            sampleCoverage[index] = UInt8((Int(sampleCoverage[index]) * 255 + sampleCount / 2) / sampleCount)
        }
        return sampleCoverage
    }

    /// Finds all edge intersections with one horizontal sample line.
    private static func intersections(on scanY: Double, in polylines: [PathFlattener.Polyline]) -> [Crossing] {
        var crossings: [Crossing] = []
        for polyline in polylines where polyline.points.count > 1 {
            for index in polyline.points.indices {
                let start = polyline.points[index]
                let end = polyline.points[(index + 1) % polyline.points.count]
                guard start.x.isFinite, start.y.isFinite, end.x.isFinite, end.y.isFinite else { continue }

                let direction: Int
                if start.y <= scanY, end.y > scanY {
                    direction = 1
                } else if end.y <= scanY, start.y > scanY {
                    direction = -1
                } else {
                    continue
                }

                let fraction = (scanY - start.y) / (end.y - start.y)
                let intersectionX = start.x + fraction * (end.x - start.x)
                guard intersectionX.isFinite else { continue }
                crossings.append(Crossing(x: intersectionX, direction: direction))
            }
        }

        crossings.sort { $0.x < $1.x }
        return crossings
    }
}
