//
// GraphicsContext+TiledShading.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

extension GraphicsContext.ResolvedShading {
    /// The shading of an image tiled from `origin`, the bottom-left corner of one tile in y-down user space.
    ///
    /// An image with no pixels gives a clear shading.
    static func tiled(
        _ image: Image, origin: Point3D, sourceRect: Rect3D, scale: Double,
        environment: EnvironmentValues,
    ) -> GraphicsContext.ResolvedShading {
        let clear = GraphicsContext.ResolvedShading.color(
            Color.Resolved(colorSpace: .sRGBLinear, red: 0, green: 0, blue: 0, opacity: 0),
        )
        guard let pixels = image.resolve(in: environment)?.image, !pixels.isEmpty, scale.isFinite,
              scale > 0,
              sourceRect.size.width > 0, sourceRect.size.height > 0
        else { return clear }
        let tileHeight = pixels.pointSize.height * sourceRect.size.height * scale
        return .tiledImage(
            pixels, origin: Point3D(x: origin.x, y: origin.y - tileHeight), sourceRect: sourceRect,
            scale: scale,
        )
    }
}
