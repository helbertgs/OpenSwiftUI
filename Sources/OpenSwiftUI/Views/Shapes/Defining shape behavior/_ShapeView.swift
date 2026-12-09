//
// _ShapeView.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Jul 23, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@frozen
public struct _ShapeView<Content, Style> where Content : Shape, Style : ShapeStyle {

    public var shape: Content
    public var style: Style
    public var fillStyle: FillStyle

    @inlinable
    public init(shape: Content, style: Style, fillStyle: FillStyle = FillStyle()) {
        self.shape = shape
        self.style = style
        self.fillStyle = fillStyle
    }
}

extension _ShapeView : View {

    /// The type of view representing the body of this view.
    ///
    /// When you create a custom view, Swift infers this type from your
    /// implementation of the required ``View/body-swift.property`` property.
    public typealias Body = Never

    /// The shape fills its path in the space it is given.
    public static func _makeView(view: _GraphValue<_ShapeView<Content, Style>>, inputs: _ViewInputs) -> _ViewOutputs {
        .makeShape(name: "_ShapeView", inputs: inputs) {
            let value = view.wrappedValue
            return ShapeDrawing(
                sizeThatFits: { value.shape.sizeThatFits($0) },
                path: { value.shape.path(in: $0) },
                style: value.style,
                drawingStyle: .fill(value.fillStyle)
            )
        }
    }
}
