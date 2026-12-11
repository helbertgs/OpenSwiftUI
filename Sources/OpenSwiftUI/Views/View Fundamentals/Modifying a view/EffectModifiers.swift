//
// EffectModifiers.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

// The modifiers of this file do not change the layout: the modified view is as big as its content. Each wraps the
// content's `displayList` in one effect item. Content is in root coordinates, so effects that need a position
// (clips, transforms) are expressed in root coordinates too.

/// Sets the opacity of its content.
@frozen
public struct _OpacityEffect: ViewModifier {
    public typealias Body = Never

    public var opacity: Double

    @inlinable
    public init(opacity: Double) {
        self.opacity = opacity
    }

    public static func _makeView(
        modifier: _GraphValue<_OpacityEffect>, inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        .makeModifier(
            name: "OpacityEffect", modifier: modifier, inputs: inputs, body: body,
            draw: { effect, _, list in
                .wrapping(list, in: .opacity(effect.opacity))
            }
        )
    }
}

/// Sets the blend mode of its content.
@frozen
public struct _BlendModeEffect: ViewModifier {
    public typealias Body = Never

    public var blendMode: GraphicsContext.BlendMode

    @inlinable
    public init(blendMode: GraphicsContext.BlendMode) {
        self.blendMode = blendMode
    }

    public static func _makeView(
        modifier: _GraphValue<_BlendModeEffect>, inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        .makeModifier(
            name: "BlendModeEffect", modifier: modifier, inputs: inputs, body: body,
            draw: { effect, _, list in
                .wrapping(list, in: .blendMode(effect.blendMode))
            }
        )
    }
}

/// Draws its content into a group that is composited as a whole.
@frozen
public struct _CompositingGroupEffect: ViewModifier {
    public typealias Body = Never

    @inlinable
    public init() {}

    public static func _makeView(
        modifier: _GraphValue<_CompositingGroupEffect>, inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        .makeModifier(
            name: "CompositingGroupEffect", modifier: modifier, inputs: inputs, body: body,
            draw: { _, _, list in
                .wrapping(list, in: .compositingGroup)
            }
        )
    }
}

/// Clips its content to a shape.
public struct _ClipEffect<ClipShape: Shape>: ViewModifier {
    public typealias Body = Never

    public var shape: ClipShape
    public var style: FillStyle

    @inlinable
    public init(shape: ClipShape, style: FillStyle = FillStyle()) {
        self.shape = shape
        self.style = style
    }

    public static func _makeView(
        modifier: _GraphValue<_ClipEffect<ClipShape>>, inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        .makeModifier(
            name: "ClipEffect", modifier: modifier, inputs: inputs, body: body,
            draw: { effect, drawing, list in
                let path = effect.shape.path(in: drawing.bounds)
                return .wrapping(
                    list, in: .clip(path, effect.style, []),
                    frame: { content in
                        let clip = path.boundingRect
                        return clip.isNull ? content : GraphicsContext.intersection(content, clip)
                    }
                )
            }
        )
    }
}

/// Masks its content with the alpha of a view.
public struct _MaskEffect<Mask: View>: ViewModifier {
    public typealias Body = Never

    public var mask: Mask
    public var alignment: Alignment

    @inlinable
    public init(mask: Mask, alignment: Alignment = .center) {
        self.mask = mask
        self.alignment = alignment
    }

    /// The mask is laid out in the bounds of the content and recorded as `.mask(list, [])`.
    public static func _makeView(
        modifier: _GraphValue<_MaskEffect<Mask>>, inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        let graph = inputs.graph
        let attribute = modifier.attribute(in: graph)
        let mask = _ViewOutputs.makeSecondary(
            name: "MaskEffect.mask",
            view: graph.rule(name: "MaskEffect.view") { attribute.wrappedValue.mask },
            alignment: graph.rule(name: "MaskEffect.alignment") { attribute.wrappedValue.alignment },
            inputs: inputs
        )
        return .makeModifier(
            name: "MaskEffect", modifier: modifier, inputs: inputs, body: body,
            draw: { _, _, list in
                .wrapping(list, in: .mask(mask.displayList?.wrappedValue ?? DisplayList(), []))
            }
        )
    }
}

/// Adds a shadow to its content.
@frozen
public struct _ShadowEffect: ViewModifier {
    public typealias Body = Never

    public var color: Color
    public var radius: Double
    public var offset: Size3D

    @inlinable
    public init(color: Color, radius: Double, offset: Size3D) {
        self.color = color
        self.radius = radius
        self.offset = offset
    }

    public static func _makeView(
        modifier: _GraphValue<_ShadowEffect>, inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        .makeModifier(
            name: "ShadowEffect", modifier: modifier, inputs: inputs, body: body,
            draw: { effect, _, list in
                let filter = GraphicsContext.Filter.shadow(
                    color: effect.color, radius: effect.radius, x: effect.offset.width,
                    y: effect.offset.height
                )
                // The shadow paints outside the content: the frame covers the content, its blur and its offset.
                return .wrapping(
                    list, in: .filter(filter),
                    frame: { content in
                        let spread = max(effect.radius, 0) * 3
                        let shadow = content.offsetBy(dx: effect.offset.width, dy: effect.offset.height)
                        return Self.union(content, Self.grown(shadow, by: spread))
                    }
                )
            }
        )
    }

    static func grown(_ rect: Rect3D, by amount: Double) -> Rect3D {
        Rect3D(
            x: rect.minX - amount, y: rect.minY - amount, width: rect.size.width + 2 * amount,
            height: rect.size.height + 2 * amount
        )
    }

    static func union(_ a: Rect3D, _ b: Rect3D) -> Rect3D {
        let minX = min(a.minX, b.minX)
        let minY = min(a.minY, b.minY)
        return Rect3D(
            x: minX, y: minY, width: max(a.maxX, b.maxX) - minX, height: max(a.maxY, b.maxY) - minY
        )
    }
}

/// Blurs its content.
@frozen
public struct _BlurEffect: ViewModifier {
    public typealias Body = Never

    public var radius: Double
    public var isOpaque: Bool

    @inlinable
    public init(radius: Double, isOpaque: Bool) {
        self.radius = radius
        self.isOpaque = isOpaque
    }

    public static func _makeView(
        modifier: _GraphValue<_BlurEffect>, inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        .makeModifier(
            name: "BlurEffect", modifier: modifier, inputs: inputs, body: body,
            draw: { effect, _, list in
                .wrapping(
                    list, in: .filter(.blur(radius: effect.radius)),
                    frame: { _ShadowEffect.grown($0, by: max(effect.radius, 0) * 3) }
                )
            }
        )
    }
}

/// Moves the drawing of its content. The layout does not change.
@frozen
public struct _OffsetEffect: ViewModifier {
    public typealias Body = Never

    public var offset: Size3D

    @inlinable
    public init(offset: Size3D) {
        self.offset = offset
    }

    public static func _makeView(
        modifier: _GraphValue<_OffsetEffect>, inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        .makeModifier(
            name: "OffsetEffect", modifier: modifier, inputs: inputs, body: body,
            draw: { effect, _, list in
                .transforming(list, by: .translation(x: effect.offset.width, y: effect.offset.height))
            },
            hitTest: { effect, _, content in
                content?.translated(dx: effect.offset.width, dy: effect.offset.height)
            }
        )
    }
}

/// Applies a transform to the drawing of its content around an anchor. The layout does not change.
@frozen
public struct _TransformEffect: ViewModifier {
    public typealias Body = Never

    public var transform: AffineTransform3D
    public var anchor: UnitPoint

    @inlinable
    public init(transform: AffineTransform3D, anchor: UnitPoint = .zero) {
        self.transform = transform
        self.anchor = anchor
    }

    /// `translate(anchor) × transform × translate(-anchor)`, with the anchor in the bounds of the view.
    public static func _makeView(
        modifier: _GraphValue<_TransformEffect>, inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        .makeModifier(
            name: "TransformEffect", modifier: modifier, inputs: inputs, body: body,
            draw: { effect, drawing, list in
                .transforming(list, by: effect.aboutAnchor(in: drawing.bounds))
            }
        )
    }

    /// The transform in root coordinates: the anchor goes to the origin, the transform applies, the anchor returns.
    func aboutAnchor(in bounds: Rect3D) -> AffineTransform3D {
        let point = (
            x: bounds.minX + anchor.x * bounds.size.width, y: bounds.minY + anchor.y * bounds.size.height
        )
        return AffineTransform3D.translation(x: -point.x, y: -point.y)
            .concatenating(transform)
            .concatenating(.translation(x: point.x, y: point.y))
    }
}

public extension View {
    /// Sets the transparency of this view, from 0 (clear) to 1 (opaque).
    func opacity(_ opacity: Double) -> some View {
        modifier(_OpacityEffect(opacity: opacity))
    }

    /// Composes this view with its background using a blend mode.
    func blendMode(_ blendMode: GraphicsContext.BlendMode) -> some View {
        modifier(_BlendModeEffect(blendMode: blendMode))
    }

    /// Composites the view's descendants together before the view's effects are applied.
    func compositingGroup() -> some View {
        modifier(_CompositingGroupEffect())
    }

    /// Composites this view's contents into an offscreen image before the other effects.
    ///
    /// Here this is equivalent to ``compositingGroup()``: the backends composite groups offscreen already, so
    /// `opaque` and `colorMode` are accepted and ignored.
    func drawingGroup(opaque _: Bool = false, colorMode _: ColorRenderingMode = .nonLinear)
        -> some View
    {
        modifier(_CompositingGroupEffect())
    }

    /// Clips this view to its bounding frame.
    func clipped(antialiased: Bool = false) -> some View {
        modifier(_ClipBoundsEffect(style: FillStyle(antialiased: antialiased)))
    }

    /// Clips this view to its bounding rectangle, using a shape as the clipping region.
    func clipShape<S: Shape>(_ shape: S, style: FillStyle = FillStyle()) -> some View {
        modifier(_ClipEffect(shape: shape, style: style))
    }

    /// Masks this view using the alpha channel of the given view.
    func mask<Mask: View>(alignment: Alignment = .center, @ViewBuilder _ mask: () -> Mask)
        -> some View
    {
        modifier(_MaskEffect(mask: mask(), alignment: alignment))
    }

    /// Adds a shadow to this view.
    ///
    /// The default color is black at 33% opacity, in linear sRGB.
    func shadow(
        color: Color = Color(.sRGBLinear, white: 0, opacity: 0.33), radius: Double, x: Double = 0,
        y: Double = 0
    ) -> some View {
        modifier(_ShadowEffect(color: color, radius: radius, offset: Size3D(width: x, height: y)))
    }

    /// Applies a Gaussian blur to this view. `opaque` is recorded and ignored.
    func blur(radius: Double, opaque: Bool = false) -> some View {
        modifier(_BlurEffect(radius: radius, isOpaque: opaque))
    }

    /// Offsets this view's drawing by the given amount. The layout is not affected.
    func offset(x: Double = 0, y: Double = 0) -> some View {
        modifier(_OffsetEffect(offset: Size3D(width: x, height: y)))
    }

    /// Offsets this view's drawing by the given size. The layout is not affected.
    func offset(_ offset: Size3D) -> some View {
        modifier(_OffsetEffect(offset: offset))
    }

    /// Offsets this view's drawing by the given point. The layout is not affected.
    func offset(_ offset: Point3D) -> some View {
        modifier(_OffsetEffect(offset: Size3D(width: offset.x, height: offset.y)))
    }

    /// Rotates this view's rendered output in two dimensions around `anchor`. The layout is not affected.
    func rotationEffect(_ angle: Angle2D, anchor: UnitPoint = .center) -> some View {
        modifier(_TransformEffect(transform: .rotation(angle), anchor: anchor))
    }

    /// Scales this view's rendered output by `s` in both dimensions.
    func scaleEffect(_ s: Double, anchor: UnitPoint = .center) -> some View {
        modifier(_TransformEffect(transform: .scale(x: s, y: s), anchor: anchor))
    }

    /// Scales this view's rendered output by `x` and `y`.
    func scaleEffect(x: Double = 1, y: Double = 1, anchor: UnitPoint = .center) -> some View {
        modifier(_TransformEffect(transform: .scale(x: x, y: y), anchor: anchor))
    }

    /// Scales this view's rendered output by the width and height of `s`.
    func scaleEffect(_ s: Size3D, anchor: UnitPoint = .center) -> some View {
        modifier(_TransformEffect(transform: .scale(x: s.width, y: s.height), anchor: anchor))
    }

    /// Applies an affine transformation to this view's rendered output, about its top-leading corner.
    func transformEffect(_ transform: AffineTransform3D) -> some View {
        modifier(_TransformEffect(transform: transform, anchor: .zero))
    }
}

/// Clips its content to its own bounds (`.clipped()`).
struct _ClipBoundsEffect: ViewModifier {
    typealias Body = Never

    var style: FillStyle

    static func _makeView(
        modifier: _GraphValue<_ClipBoundsEffect>, inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        .makeModifier(
            name: "ClipBoundsEffect", modifier: modifier, inputs: inputs, body: body,
            draw: { effect, drawing, list in
                .wrapping(
                    list, in: .clip(Path(drawing.bounds), effect.style, []),
                    frame: { GraphicsContext.intersection($0, drawing.bounds) }
                )
            }
        )
    }
}
