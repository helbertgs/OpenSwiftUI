//
// Pixel+Region.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import Foundation
import OpenSpatial

extension Pixel {

    struct Region: Equatable, Sendable {
        /// The first column inside the region.
        let minX: Int

        /// The first row inside the region.
        let minY: Int

        /// The column after the last one inside the region.
        let maxX: Int

        /// The row after the last one inside the region.
        let maxY: Int

        /// The number of columns in the region.
        var width: Int { maxX - minX }

        /// The number of rows in the region.
        var height: Int { maxY - minY }

        /// The pixels shared by this region and another one.
        /// - Parameter other: The region to intersect with.
        /// - Returns: The common region, or nil when they do not overlap.
        func intersection(_ other: Pixel.Region) -> Pixel.Region? {
            let firstX = max(minX, other.minX)
            let firstY = max(minY, other.minY)
            let lastX = min(maxX, other.maxX)
            let lastY = min(maxY, other.maxY)
            guard firstX < lastX, firstY < lastY else { return nil }
            return Pixel.Region(minX: firstX, minY: firstY, maxX: lastX, maxY: lastY)
        }

        /// Creates a region from explicit bounds.
        /// - Parameters:
        ///   - minX: The first column.
        ///   - minY: The first row.
        ///   - maxX: The column after the last one.
        ///   - maxY: The row after the last one.
        init(minX: Int, minY: Int, maxX: Int, maxY: Int) {
            self.minX = minX
            self.minY = minY
            self.maxX = maxX
            self.maxY = maxY
        }

        /// Creates the smallest pixel region that contains finite points, grown by a margin and clamped to a bitmap.
        /// - Parameters:
        ///   - points: The points to measure.
        ///   - margin: The number of pixels added on every side before clamping.
        ///   - width: The bitmap width in pixels.
        ///   - height: The bitmap height in pixels.
        /// - Returns: The clamped region, or nil when the points have no visible area.
        init?(boundingBoxOf points: [Point3D], margin: Int, width: Int, height: Int) {
            var lowX = Double.infinity
            var lowY = Double.infinity
            var highX = -Double.infinity
            var highY = -Double.infinity
            for point in points where point.x.isFinite && point.y.isFinite {
                lowX = min(lowX, point.x)
                highX = max(highX, point.x)
                lowY = min(lowY, point.y)
                highY = max(highY, point.y)
            }
            guard lowX <= highX, lowY <= highY else { return nil }

            let padding = Double(margin)
            let firstX = Int(max(0, min(Double(width), (lowX - padding).rounded(.down))))
            let firstY = Int(max(0, min(Double(height), (lowY - padding).rounded(.down))))
            let lastX = Int(max(0, min(Double(width), (highX + padding).rounded(.up))))
            let lastY = Int(max(0, min(Double(height), (highY + padding).rounded(.up))))
            guard firstX < lastX, firstY < lastY else { return nil }
            self.init(minX: firstX, minY: firstY, maxX: lastX, maxY: lastY)
        }

        /// Creates the smallest pixel region that contains finite polylines, clamped to a bitmap.
        /// - Parameters:
        ///   - polylines: The contours to measure.
        ///   - width: The bitmap width in pixels.
        ///   - height: The bitmap height in pixels.
        /// - Returns: The clamped region, or nil when the polylines have no visible point.
        init?(boundingBoxOf polylines: [PathFlattener.Polyline], width: Int, height: Int) {
            var lowX = Double.infinity
            var lowY = Double.infinity
            var highX = -Double.infinity
            var highY = -Double.infinity
            for polyline in polylines {
                for point in polyline.points where point.x.isFinite && point.y.isFinite {
                    lowX = min(lowX, point.x)
                    highX = max(highX, point.x)
                    lowY = min(lowY, point.y)
                    highY = max(highY, point.y)
                }
            }
            guard lowX <= highX, lowY <= highY else { return nil }

            let firstX = Int(max(0, min(Double(width), lowX.rounded(.down))))
            let firstY = Int(max(0, min(Double(height), lowY.rounded(.down))))
            let lastX = Int(max(0, min(Double(width), highX.rounded(.up))))
            let lastY = Int(max(0, min(Double(height), highY.rounded(.up))))
            guard firstX < lastX, firstY < lastY else { return nil }
            self.init(minX: firstX, minY: firstY, maxX: lastX, maxY: lastY)
        }
    }
}
