//
// Canvas.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Jan 2, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

/// A view type that supports immediate mode drawing.
public struct Canvas<Symbols: View>: Copyable, View {
    public typealias Body = Never

    // MARK: - Managing opacity and color

    /// A Boolean that indicates whether the canvas is fully opaque.
    public let isOpaque: Bool

    /// The working color space and storage format of the canvas.
    public let colorMode: ColorRenderingMode

    // MARK: - Referencing symbols

    /// A view that provides child views that you can use in the drawing callback.
    public let symbols: Symbols

    // MARK: - Rendering

    /// A Boolean that indicates whether the canvas can present its contents to its parent view asynchronously.
    public let rendersAsynchronously: Bool

    /// The drawing callback that you use to draw into the canvas.
    public let renderer: (inout GraphicsContext, Size3D) -> Void

    // MARK: - Initializers

    /// Creates and configures a canvas that you supply with renderable child views.
    /// - Parameters:
    ///   - opaque: A Boolean that indicates whether the canvas is fully opaque. You might be able to improve performance by setting this value to true, but then drawing a non-opaque image into the context produces undefined results. The default is false.
    ///   - colorMode: A working color space and storage format of the canvas. The default is ``ColorRenderingMode.nonLinear``.
    ///   - rendersAsynchronously: A Boolean that indicates whether the canvas can present its contents to its parent view asynchronously. The default is false.
    ///   - renderer: A closure in which you conduct immediate mode drawing. The closure takes two inputs: a context that you use to issue drawing commands and a size — representing the current size of the canvas — that you can use to customize the content. The canvas calls the renderer any time it needs to redraw the content.
    ///   - symbols: A ``ViewBuilder`` that you use to supply OpenSwiftUI views to the canvas for use during drawing. Uniquely tag each view using the ``View/tag(_:)`` modifier, so that you can find them from within your renderer using the ``resolveSymbol(id:)`` method.
    public init(
        opaque: Bool = false, colorMode: ColorRenderingMode = .nonLinear,
        rendersAsynchronously: Bool = false,
        renderer: @escaping (inout GraphicsContext, Size3D) -> Void, @ViewBuilder symbols: () -> Symbols,
    ) {
        isOpaque = opaque
        self.colorMode = colorMode
        self.rendersAsynchronously = rendersAsynchronously
        self.symbols = symbols()
        self.renderer = renderer
    }
}

public extension Canvas where Symbols == EmptyView {
    /// Creates and configures a canvas.
    ///
    /// - Parameters:
    ///   - opaque: A Boolean that indicates whether the canvas is fully opaque. You might be able to improve performance by setting this value to true, but then drawing a non-opaque image into the context produces undefined results. The default is false.
    ///   - colorMode: A working color space and storage format of the canvas. The default is ``ColorRenderingMode.nonLinear``.
    ///   - rendersAsynchronously: A Boolean that indicates whether the canvas can present its contents to its parent view asynchronously. The default is false.
    ///   - renderer: A closure in which you conduct immediate mode drawing. The closure takes two inputs: a context that you use to issue drawing commands and a size — representing the current size of the canvas — that you can use to customize the content. The canvas calls the renderer any time it needs to redraw the content.
    init(
        opaque: Bool = false, colorMode: ColorRenderingMode = .nonLinear,
        rendersAsynchronously: Bool = false, renderer: @escaping (inout GraphicsContext, Size3D) -> Void,
    ) {
        isOpaque = opaque
        self.colorMode = colorMode
        self.rendersAsynchronously = rendersAsynchronously
        symbols = EmptyView()
        self.renderer = renderer
    }
}

/// A descriptor carrying the geometry and drawing closure needed to render a canvas.
public extension Canvas {
    /// A canvas fills the space it is given (`10 x 10` when nothing is proposed). Its renderer is run each time
    /// the canvas, its size or the environment changes, and the recording is placed at the canvas's frame as a
    /// sub-list under a translation, so the renderer draws in the canvas's own space with the origin at its
    /// top-left corner.
    ///
    /// `opaque` and `colorMode` reach the renderer through the context's environment (`canvasIsOpaque`,
    /// `canvasColorMode`): the display list has no field for them and no backend reads them yet.
    /// `rendersAsynchronously` is ignored, as documented.
    static func _makeView(view: _GraphValue<Canvas<Symbols>>, inputs: _ViewInputs)
        -> _ViewOutputs
    {
        .makePrimitive(
            name: "Canvas",
            inputs: inputs,
            layoutComputer: { .flexible(ideal: idealPrimitiveSize) },
            draw: {
                let canvas = view.wrappedValue
                let bounds = inputs.bounds
                var environment = inputs.environment.wrappedValue
                environment.canvasIsOpaque = canvas.isOpaque
                environment.canvasColorMode = canvas.colorMode
                let list = GraphicsContext.record(size: bounds.size, environment: environment) { context in
                    canvas.renderer(&context, bounds.size)
                }
                let translation = AffineTransform3D.identity.translated(
                    by: Vector3D(x: bounds.minX, y: bounds.minY, z: 0),
                )
                return [DisplayList.Item(frame: bounds, value: .effect(.transform(translation), list))]
            },
        )
    }
}

extension EnvironmentValues {
    // Whether the canvas being drawn was made `opaque`.
    var canvasIsOpaque: Bool {
        get { self[CanvasIsOpaqueEntryKey.self] }
        set { self[CanvasIsOpaqueEntryKey.self] = newValue }
    }

    // The color mode of the canvas being drawn.
    var canvasColorMode: ColorRenderingMode {
        get { self[CanvasColorModeEntryKey.self] }
        set { self[CanvasColorModeEntryKey.self] = newValue }
    }
}

struct CanvasRenderDescriptor: @unchecked Sendable {
    /// The origin at which the canvas is drawn.
    let origin: Point3D

    /// The size of the canvas drawing area.
    let size: Size3D

    /// The drawing closure invoked with a graphics context and the canvas size.
    let draw: @MainActor (inout GraphicsContext, Size3D) -> Void
}

private struct CanvasIsOpaqueEntryKey: EnvironmentKey {
    static var defaultValue: Bool { false }
}

private struct CanvasColorModeEntryKey: EnvironmentKey {
    static var defaultValue: ColorRenderingMode { .nonLinear }
}
