//
// CoverageMask.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import Foundation
import OpenSpatial

struct CoverageMask: Equatable, Sendable {
    /// A fail-closed mask that gives zero coverage at every coordinate.
    static let empty = CoverageMask(width: 0, height: 0, bounds: Pixel.Region(minX: 0, minY: 0, maxX: 0, maxY: 0), values: [])

    /// The width of the covered bitmap in pixels.
    let width: Int

    /// The height of the covered bitmap in pixels.
    let height: Int

    /// The pixels that can have non-zero coverage; everything else is uncovered.
    let bounds: Pixel.Region

    /// Row-major coverage values for `bounds`, one byte per pixel.
    let values: [UInt8]

    /// Creates a coverage mask by rasterizing a path with the selected fill rule.
    /// - Parameters:
    ///   - path: The path defining the clipping region.
    ///   - evenOdd: Whether the even-odd rule is used (otherwise non-zero) used to determine interior regions.
    ///   - width: The clipping surface width in pixels.
    ///   - height: The clipping surface height in pixels.
    /// - Returns: A mask when its dimensions are valid.
    init?(path: Path, transform: AffineTransform3D = .identity, evenOdd: Bool, width: Int, height: Int) {
        self.init(polylines: PathFlattener.Cache.shared.flatten(path, transform: transform), evenOdd: evenOdd, width: width, height: height)
    }

    /// Creates a coverage mask from device-space polylines.
    init?(polylines: [PathFlattener.Polyline], evenOdd: Bool, width: Int, height: Int) {
        let (_, overflow) = width.multipliedReportingOverflow(by: height)
        guard width > 0, height > 0, overflow == false else { return nil }
        self.width = width
        self.height = height
        if let region = Pixel.Region(boundingBoxOf: polylines, width: width, height: height) {
            bounds = region
            values = ScanlineRasterizer.compactCoverage(for: polylines, evenOdd: evenOdd, region: region)
        } else {
            bounds = Pixel.Region(minX: 0, minY: 0, maxX: 0, maxY: 0)
            values = []
        }
    }

    /// Intersects this mask with another mask of matching dimensions.
    /// - Parameter other: The additional clipping coverage to intersect.
    /// - Returns: The combined mask, or nil if the dimensions differ.
    func intersecting(_ other: CoverageMask) -> CoverageMask? {
        guard width == other.width, height == other.height else { return nil }
        guard let common = bounds.intersection(other.bounds) else {
            return CoverageMask(
                width: width,
                height: height,
                bounds: Pixel.Region(minX: 0, minY: 0, maxX: 0, maxY: 0),
                values: []
            )
        }
        var combined = [UInt8](repeating: 0, count: common.width * common.height)
        for y in common.minY..<common.maxY {
            for x in common.minX..<common.maxX {
                let first = Int(values[(y - bounds.minY) * bounds.width + x - bounds.minX])
                let second = Int(other.values[(y - other.bounds.minY) * other.bounds.width + x - other.bounds.minX])
                combined[(y - common.minY) * common.width + x - common.minX] = UInt8((first * second + 127) / 255)
            }
        }
        return CoverageMask(width: width, height: height, bounds: common, values: combined)
    }

    /// Returns coverage at a pixel coordinate.
    /// - Parameters:
    ///   - x: The pixel column.
    ///   - y: The pixel row.
    /// - Returns: The coverage byte, or nil when the coordinate is outside the mask.
    func coverage(atX x: Int, y: Int) -> UInt8? {
        guard x >= 0, x < width, y >= 0, y < height else { return nil }
        guard x >= bounds.minX, x < bounds.maxX, y >= bounds.minY, y < bounds.maxY else { return 0 }
        return values[(y - bounds.minY) * bounds.width + x - bounds.minX]
    }

    /// Creates a mask from a bitmap of coverage values placed at a pixel position, cropped to the surface.
    /// - Returns: `nil` when nothing of the bitmap is on the surface.
    init?(bitmap: [UInt8], width bitmapWidth: Int, height bitmapHeight: Int, x: Int, y: Int, surfaceWidth: Int, surfaceHeight: Int) {
        guard bitmapWidth > 0, bitmapHeight > 0, bitmap.count == bitmapWidth * bitmapHeight,
              let area = Pixel.Region(minX: x, minY: y, maxX: x + bitmapWidth, maxY: y + bitmapHeight)
                  .intersection(Pixel.Region(minX: 0, minY: 0, maxX: surfaceWidth, maxY: surfaceHeight)) else { return nil }
        var cropped = [UInt8](repeating: 0, count: area.width * area.height)
        for row in 0..<area.height {
            let source = (area.minY + row - y) * bitmapWidth + (area.minX - x)
            let destination = row * area.width
            cropped.replaceSubrange(destination..<destination + area.width, with: bitmap[source..<source + area.width])
        }
        self.init(width: surfaceWidth, height: surfaceHeight, bounds: area, values: cropped)
    }

    /// Creates a mask from already-combined coverage bytes.
    /// - Parameters:
    ///   - width: The clipping surface width in pixels.
    ///   - height: The clipping surface height in pixels.
    ///   - bounds: The pixels described by `values`.
    ///   - values: Row-major per-pixel coverage values for `bounds`.
    private init(width: Int, height: Int, bounds: Pixel.Region, values: [UInt8]) {
        self.width = width
        self.height = height
        self.bounds = bounds
        self.values = values
    }
}
