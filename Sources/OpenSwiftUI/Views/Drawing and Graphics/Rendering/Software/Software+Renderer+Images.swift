//
// Software+Renderer+Images.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import OpenSpatial

extension Software.Renderer.Engine {

    /// Draws a bitmap into its destination rectangle, under the current transform.
    mutating func drawImage(_ image: GraphicsImage, _ drawing: ImageDrawing, _ state: Software.Renderer.State) throws(RenderingError) {
        guard !image.isEmpty, !drawing.destination.isNull, drawing.destination.size.width > 0, drawing.destination.size.height > 0,
              let inverse = state.transform.inverted() else { return }
        var tint: Software.Paint?
        if drawing.isTemplate, let shading = drawing.tint {
            tint = try Software.Paint(shading, transform: state.transform)
            if tint == nil { return }
        }
        let paint = Software.Paint(kind: .image(Software.ImageSampler(image: image, drawing: drawing, inverse: inverse, tint: tint)))
        try fill(Path(drawing.destination), evenOdd: false, paint: paint, antialiased: drawing.isAntialiased, state)
    }
}
