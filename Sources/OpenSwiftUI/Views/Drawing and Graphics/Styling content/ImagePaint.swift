//
// ImagePaint.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

/// A shape style that fills a shape with a tiled image.
public struct ImagePaint: ShapeStyle {
    /// The image to be drawn.
    public var image: Image

    /// A unit-space rectangle defining how much of the source image to draw. The default selects the whole image.
    public var sourceRect: Rect3D

    /// A scale factor applied to the image during rendering.
    public var scale: Double

    /// Creates an image paint.
    public init(
        image: Image,
        sourceRect: Rect3D = Rect3D(origin: .zero, size: Size3D(width: 1, height: 1, depth: 0)),
        scale: Double = 1,
    ) {
        self.image = image
        self.sourceRect = sourceRect
        self.scale = scale
    }

    /// The paint after the image is looked up in an environment.
    public struct Resolved: ShapeStyle {
        public typealias Resolved = ImagePaint.Resolved

        let image: GraphicsImage?
        let sourceRect: Rect3D
        let scale: Double

        public func resolve(in _: EnvironmentValues) -> ImagePaint.Resolved {
            self
        }
    }

    public func resolve(in environment: EnvironmentValues) -> ImagePaint.Resolved {
        Resolved(image: image.resolve(in: environment)?.image, sourceRect: sourceRect, scale: scale)
    }
}

extension ImagePaint.Resolved: ResolvedShadingConvertible {
    func resolvedShading(in bounds: Rect3D) -> GraphicsContext.ResolvedShading {
        guard let image, !image.isEmpty, scale.isFinite, scale > 0, sourceRect.size.width > 0,
              sourceRect.size.height > 0
        else {
            return .color(Color.Resolved(colorSpace: .sRGBLinear, red: 0, green: 0, blue: 0, opacity: 0))
        }
        // The first tile sits at the top-left corner of the shape.
        return .tiledImage(
            image, origin: Point3D(x: bounds.minX, y: bounds.minY), sourceRect: sourceRect, scale: scale,
        )
    }
}

public extension ShapeStyle where Self == ImagePaint {
    /// A shape style that fills a shape with an image.
    static func image(
        _ image: Image,
        sourceRect: Rect3D = Rect3D(origin: .zero, size: Size3D(width: 1, height: 1, depth: 0)),
        scale: Double = 1,
    ) -> ImagePaint {
        ImagePaint(image: image, sourceRect: sourceRect, scale: scale)
    }
}
