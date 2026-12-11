//
// RenderingDemoScene.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

/// The drawing of the rendering demo: a gradient, a stroke, a clipped image and a text.
///
/// The sample records it with `GraphicsContext.record` and shows it in a window. The tests record the same drawing and compare
/// the software output with a golden. It lives in the library so both use one definition.
enum RenderingDemoScene {
    /// The size of the scene, in points.
    static let size = Size3D(width: 360, height: 240)

    /// Draws the scene into `context`.
    static func draw(into context: inout GraphicsContext) {
        context.fill(
            Path(Rect3D(x: 0, y: 0, width: size.width, height: size.height)),
            with: .color(Color(red: 0.96, green: 0.96, blue: 0.97)),
        )

        // A linear-gradient rounded rectangle.
        let card = Rect3D(x: 20, y: 20, width: 200, height: 100)
        context.fill(
            Path(roundedRect: card, cornerRadius: 20),
            with: .linearGradient(
                Gradient(colors: [.blue, .purple]), startPoint: Point3D(x: card.minX, y: card.minY),
                endPoint: Point3D(x: card.maxX, y: card.maxY),
            ),
        )

        // A stroked circle.
        context.stroke(
            Path(ellipseIn: Rect3D(x: 240, y: 20, width: 100, height: 100)), with: .color(.orange),
            lineWidth: 6,
        )

        // An image clipped to a circle.
        let frame = Rect3D(x: 20, y: 136, width: 80, height: 80)
        var clipped = context
        clipped.clip(to: Path(ellipseIn: frame))
        clipped.draw(picture, in: frame)

        // A text.
        context.draw(
            Text(verbatim: "OpenSwiftUI").font(.largeTitle),
            in: Rect3D(x: 116, y: 156, width: 230, height: 50),
        )
    }

    /// A 64×64 image of stripes and a gradient, made by the same drawing API.
    private static var picture: Image {
        Image(size: Size3D(width: 64, height: 64)) { context in
            context.fill(
                Path(Rect3D(x: 0, y: 0, width: 64, height: 64)),
                with: .linearGradient(
                    Gradient(colors: [.yellow, .green]), startPoint: .zero, endPoint: Point3D(x: 64, y: 64),
                ),
            )
            for i in 0 ..< 4 {
                context.fill(
                    Path(Rect3D(x: Double(i) * 16 + 4, y: 0, width: 8, height: 64)),
                    with: .color(Color(red: 0, green: 0, blue: 0).opacity(0.25)),
                )
            }
        }
    }

    /// Records the scene into a display list.
    static func displayList() -> DisplayList {
        GraphicsContext.record(size: size, draw(into:))
    }
}
