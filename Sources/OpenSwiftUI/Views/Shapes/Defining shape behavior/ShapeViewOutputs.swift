//
// ShapeViewOutputs.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

/// What a shape view needs to measure and draw itself, read afresh each time the view changes.
struct ShapeDrawing {

    /// How big the shape wants to be for a proposal. A shape takes the proposal and is `10 x 10` when nothing is
    /// proposed (`Shape.sizeThatFits`).
    var sizeThatFits: (ProposedViewSize) -> Size3D

    /// The item to draw in `bounds`, in the given environment.
    var draw: (_ bounds: Rect3D, _ environment: EnvironmentValues) -> DisplayList.Item
}

extension ShapeDrawing {

    /// A shape drawn with `style`. The path is the shape's path in `bounds`, in root coordinates.
    init<Style: ShapeStyle>(
        sizeThatFits: @escaping (ProposedViewSize) -> Size3D,
        path: @escaping (Rect3D) -> Path,
        style: Style,
        drawingStyle: PathDrawingStyle
    ) {
        self.sizeThatFits = sizeThatFits
        self.draw = { bounds, environment in
            let path = path(bounds)
            let shading = style._resolveShading(in: bounds, environment: environment)
            var frame = bounds
            if case .stroke(let stroke) = drawingStyle {
                // A stroke paints outside the bounds of its path.
                let outline = path.strokedPath(stroke).boundingRect
                if !outline.isNull { frame = outline }
            }
            return .drawing(.shape(path, shading, drawingStyle), in: frame)
        }
    }
}

@MainActor
extension _ViewOutputs {

    /// The outputs of a view that draws one shape.
    static func makeShape(name: String, inputs: _ViewInputs, drawing: @escaping () -> ShapeDrawing) -> _ViewOutputs {
        let graph = inputs.graph
        let shape = graph.rule(name: "\(name).drawing") { drawing() }
        return _ViewOutputs(
            layoutComputer: graph.rule(name: "\(name).layoutComputer") {
                let shape = shape.wrappedValue
                return LayoutComputer { shape.sizeThatFits($0) }
            },
            preferences: PreferencesOutputs(),
            displayList: graph.rule(name: "\(name).displayList") {
                let shape = shape.wrappedValue
                return DisplayList(items: [shape.draw(inputs.bounds, inputs.environment.wrappedValue)])
            }
        )
    }
}
