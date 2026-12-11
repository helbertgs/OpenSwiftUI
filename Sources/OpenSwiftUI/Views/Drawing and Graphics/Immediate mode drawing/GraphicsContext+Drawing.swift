//
// GraphicsContext+Drawing.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

public extension GraphicsContext {
    /// Draws a resolved image into the context, aligning an anchor of the image to a point.
    ///
    /// - Parameters:
    ///   - image: The ``GraphicsContext/ResolvedImage`` to draw.
    ///   - point: A point within the rectangle of the image to anchor, in the current user space.
    ///   - anchor: A unit point within the image's own size that is placed at `point`. The default is the center.
    func draw(
        _ image: GraphicsContext.ResolvedImage, at point: Point3D, anchor: UnitPoint = .center,
    ) {
        let size = image.size
        let origin = Point3D(x: point.x - anchor.x * size.width, y: point.y - anchor.y * size.height)
        draw(image, in: Rect3D(origin: origin, size: size))
    }

    /// Draws an image into the context, aligning an anchor of the image to a point.
    func draw(_ image: Image, at point: Point3D, anchor: UnitPoint = .center) {
        draw(resolve(image), at: point, anchor: anchor)
    }

    /// Draws resolved text so that `anchor` of its bounds sits on `point`.
    ///
    /// The text takes as much width as it needs: it wraps only at line breaks.
    func draw(
        _ text: GraphicsContext.ResolvedText, at point: Point3D, anchor: UnitPoint = .center,
    ) {
        let size = text.layout(width: nil).size
        recordText(
            text,
            origin: Point3D(x: point.x - anchor.x * size.width, y: point.y - anchor.y * size.height),
            width: nil,
        )
    }

    /// Draws a text view so that `anchor` of its bounds sits on `point`.
    func draw(_ text: Text, at point: Point3D, anchor: UnitPoint = .center) {
        draw(resolve(text), at: point, anchor: anchor)
    }
}
