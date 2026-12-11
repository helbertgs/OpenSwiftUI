//
// PrimitiveViewTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@MainActor @Suite("PrimitiveView")
struct PrimitiveViewTests {
    // MARK: - Color

    @Test func `color fills the graph`() {
        let list = displayList(of: Color.blue, size: Size3D(width: 40, height: 40))

        #expect(list.leaves.count == 1)
        #expect(list.colorFrames == [[0, 0, 40, 40]])
        guard case let .color(color) = list.leaves[0].value else {
            Issue.record("expected a color")
            return
        }
        #expect(color == .of(.blue))
    }

    @Test func `color with A nil proposal is ten by ten`() {
        #expect(measure(Color.blue, .unspecified) == Size3D(width: 10, height: 10))
        #expect(measure(Color.blue, ProposedViewSize(width: 25, height: nil)) == Size3D(width: 25, height: 10))
    }

    @Test func `color is resolved in the environment`() {
        var environment = EnvironmentValues()
        environment.colorScheme = .dark
        let list = displayList(of: Color.primary, size: Size3D(width: 4, height: 4), environment: environment)
        guard case let .color(color) = list.leaves.first?.value else {
            Issue.record("expected a color")
            return
        }
        #expect(color == Color.primary.resolve(in: environment))
    }

    // MARK: - EmptyView and shapes

    @Test func `empty view has no size and no list`() {
        #expect(measure(EmptyView(), .unspecified) == .zero)
        #expect(measure(EmptyView(), ProposedViewSize(width: 50, height: 50)) == .zero)
        #expect(displayList(of: EmptyView(), size: Size3D(width: 20, height: 20)).items.isEmpty)
    }

    private func shape(_ list: DisplayList) -> (path: Path, shading: GraphicsContext.ResolvedShading, style: PathDrawingStyle, frame: Rect3D)? {
        guard let leaf = list.leaves.first, case let .shape(path, shading, style) = leaf.value else { return nil }
        return (path, shading, style, leaf.frame)
    }

    private func box(_ path: Path) -> [Double] {
        let b = path.boundingRect
        return [b.minX, b.minY, b.size.width, b.size.height]
    }

    @Test func `fill draws the shape in the bounds`() throws {
        let list = displayList(of: Circle().fill(Color.red), size: Size3D(width: 40, height: 30))
        let drawn = try #require(shape(list))

        #expect(list.leaves.count == 1)
        #expect(drawn.path == Circle().path(in: Rect3D(x: 0, y: 0, width: 40, height: 30)))
        #expect(drawn.style == .fill(FillStyle()))
        #expect(drawn.shading == .color(.of(.red)))
        #expect(measure(Circle().fill(Color.red), .unspecified) == Size3D(width: 10, height: 10))
        #expect(measure(Circle().fill(Color.red), ProposedViewSize(width: 7, height: 9)) == Size3D(width: 7, height: 9))
    }

    @Test func `fill follows the fill style`() throws {
        let view = Rectangle().fill(Color.red, style: FillStyle(eoFill: true))
        let drawn = try #require(shape(displayList(of: view, size: Size3D(width: 10, height: 10))))
        #expect(drawn.style == .fill(FillStyle(eoFill: true)))
    }

    @Test func `stroke keeps the shape path and strokes it`() throws {
        let style = StrokeStyle(lineWidth: 4)
        let view = StrokeShapeView(shape: Circle(), style: Color.blue, strokeStyle: style, isAntialiased: true, background: EmptyView())
        let list = displayList(of: view, size: Size3D(width: 40, height: 40))
        let drawn = try #require(shape(list))

        #expect(drawn.path == Circle().path(in: Rect3D(x: 0, y: 0, width: 40, height: 40)))
        #expect(drawn.style == .stroke(style))
        #expect(drawn.shading == .color(.of(.blue)))
        // The frame covers the stroke, which spills over the bounds by half the line width.
        #expect(drawn.frame.minX < 0 && drawn.frame.maxX > 40)
    }

    @Test func `stroke border insets by half the line width`() throws {
        let style = StrokeStyle(lineWidth: 4)
        let view = StrokeBorderShapeView(shape: Rectangle(), style: Color.green, strokeStyle: style, isAntialiased: true, background: EmptyView())
        let list = displayList(of: view, size: Size3D(width: 40, height: 30))
        let drawn = try #require(shape(list))

        #expect(box(drawn.path) == [2, 2, 36, 26])
        #expect(drawn.style == .stroke(style))
        #expect(drawn.shading == .color(.of(.green)))
    }

    @Test func `the stroke border modifier draws inside the bounds`() throws {
        let list = displayList(of: Rectangle().strokeBorder(Color.green, lineWidth: 4), size: Size3D(width: 40, height: 30))
        let drawn = try #require(shape(list))
        // Whichever overload is picked, the path stays inside the bounds.
        let bounds = drawn.path.boundingRect
        #expect(bounds.minX >= -1e-9 && bounds.minY >= -1e-9)
        #expect(bounds.maxX <= 40 + 1e-9 && bounds.maxY <= 30 + 1e-9)
    }

    @Test func `a bare shape fills with the foreground style`() throws {
        var environment = EnvironmentValues()
        environment.foregroundStyle = AnyShapeStyle(Color.orange)
        let list = displayList(of: Rectangle(), size: Size3D(width: 12, height: 8), environment: environment)
        let drawn = try #require(shape(list))

        #expect(drawn.path == Rectangle().path(in: Rect3D(x: 0, y: 0, width: 12, height: 8)))
        #expect(drawn.shading == .color(.of(.orange)))
        #expect(measure(Rectangle(), .unspecified) == Size3D(width: 10, height: 10))
    }

    @Test func `a bare shape is black without A foreground style`() throws {
        let drawn = try #require(shape(displayList(of: Rectangle(), size: Size3D(width: 12, height: 8))))
        #expect(drawn.shading == .color(.of(.black)))
    }

    // MARK: - Text

    @Test func `text takes its measured size`() {
        // "AA AA" in tiny-test at 100 pt: 330 wide, one line of 120 (see TextLayoutTests).
        let text = FontFixtures.text("AA AA")
        #expect(measure(text, .unspecified) == Size3D(width: 330, height: 120))
        #expect(measure(text, ProposedViewSize(width: 1000, height: 1000)) == Size3D(width: 330, height: 120))
        let list = displayList(of: text, size: Size3D(width: 1000, height: 1000))
        // The text is centered in the graph: (1000 - 330) / 2 and (1000 - 120) / 2.
        #expect(list.leaves.count == 1)
        #expect(list.items[0].frame == Rect3D(x: 335, y: 440, width: 330, height: 120))
    }

    @Test func `a narrow proposal wraps the text`() {
        let text = FontFixtures.text("AA AA")
        // 165 pt is half of the single-line width: two lines of 120, the longest is 140 wide.
        #expect(measure(text, ProposedViewSize(width: 165, height: nil)) == Size3D(width: 140, height: 240))
        #expect(measure(text, ProposedViewSize(width: 165, height: 10)) == Size3D(width: 140, height: 240))
    }

    @Test func `text is recorded in its own space under A translation`() throws {
        let list = displayList(of: FontFixtures.text("AA AA"), size: Size3D(width: 1000, height: 1000))
        guard case let .effect(.transform(transform), inner) = list.items[0].value else {
            Issue.record("expected a translation")
            return
        }
        #expect(transform == AffineTransform3D.identity.translated(by: Vector3D(x: 335, y: 440, z: 0)))
        let leaf = try #require(inner.leaves.first)
        guard case let .text(_, origin) = leaf.value else {
            Issue.record("expected text")
            return
        }
        #expect(origin == .zero)
        #expect(leaf.frame == Rect3D(x: 0, y: 0, width: 330, height: 120))
    }

    @Test func `text reads the font from the environment`() {
        _ = FontFixtures.text("")
        var environment = EnvironmentValues()
        environment.font = .custom(FontFixtures.tinyName, size: 50)
        #expect(measure(Text(verbatim: "AA AA"), .unspecified, environment: environment) == Size3D(width: 165, height: 60))
        // A font on the text itself wins over the environment's.
        #expect(measure(FontFixtures.text("AA AA", size: 100), .unspecified, environment: environment) == Size3D(width: 330, height: 120))
    }

    @Test func `text reads the foreground style from the environment`() throws {
        var environment = EnvironmentValues()
        environment.foregroundStyle = AnyShapeStyle(Color.orange)
        let list = displayList(of: FontFixtures.text("A"), size: Size3D(width: 200, height: 200), environment: environment)
        guard case let .text(resolved, _) = try #require(list.leaves.first).value else {
            Issue.record("expected text")
            return
        }
        #expect(resolved.recorded?.shading == .color(.of(.orange)))
    }

    // MARK: - Image

    /// A 4 x 2 pixel image at scale 2, so 2 x 1 points.
    private var sample: Image {
        let pixels = [UInt8](repeating: 200, count: 4 * 2 * 4)
        return Image(graphicsImage: GraphicsImage(width: 4, height: 2, scale: 2, pixels: pixels))
    }

    private func image(_ list: DisplayList) -> (image: GraphicsImage, drawing: ImageDrawing)? {
        guard let leaf = list.leaves.first, case let .image(image, drawing) = leaf.value else { return nil }
        return (image, drawing)
    }

    @Test func `a fixed image is its pixel size over its scale`() throws {
        #expect(measure(sample, .unspecified) == Size3D(width: 2, height: 1))
        #expect(measure(sample, ProposedViewSize(width: 50, height: 50)) == Size3D(width: 2, height: 1))

        let list = displayList(of: sample, size: Size3D(width: 10, height: 10))
        let drawn = try #require(image(list))
        // Centered in the graph: (10 - 2) / 2 and (10 - 1) / 2.
        #expect(drawn.drawing.destination == Rect3D(x: 4, y: 4.5, width: 2, height: 1))
        #expect(list.items[0].frame == drawn.drawing.destination)
        #expect(drawn.image.width == 4)
        #expect(drawn.drawing.resizingMode == .stretch)
    }

    @Test func `a resizable image takes the proposal`() throws {
        let resizable = sample.resizable()
        #expect(measure(resizable, .unspecified) == Size3D(width: 2, height: 1))
        #expect(measure(resizable, ProposedViewSize(width: 30, height: 20)) == Size3D(width: 30, height: 20))

        let list = displayList(of: resizable, size: Size3D(width: 30, height: 20))
        let drawn = try #require(image(list))
        #expect(drawn.drawing.destination == Rect3D(x: 0, y: 0, width: 30, height: 20))
    }

    @Test func `an image that cannot be loaded is empty`() {
        let missing = Image("no-such-image-in-this-bundle")
        #expect(measure(missing, .unspecified) == .zero)
        #expect(displayList(of: missing, size: Size3D(width: 10, height: 10)).items.isEmpty)
    }

    // MARK: - Canvas

    @Test func `a canvas records its renderer in A sub list`() throws {
        let canvas = Canvas { context, size in
            context.fill(Circle().path(in: Rect3D(origin: .zero, size: size)), with: .color(.red))
        }
        let list = displayList(of: canvas, size: Size3D(width: 30, height: 20))

        #expect(list.items.count == 1)
        guard case let .effect(.transform(transform), inner) = list.items[0].value else {
            Issue.record("expected a sub-list under a translation")
            return
        }
        #expect(transform == .identity)
        #expect(list.items[0].frame == Rect3D(x: 0, y: 0, width: 30, height: 20))
        let leaf = try #require(inner.leaves.first)
        guard case let .shape(path, shading, style) = leaf.value else {
            Issue.record("expected a shape")
            return
        }
        #expect(path == Circle().path(in: Rect3D(x: 0, y: 0, width: 30, height: 20)))
        #expect(shading == .color(.of(.red)))
        #expect(style == .fill(FillStyle()))
    }

    @Test func `a canvas fills the space and draws at its origin`() {
        #expect(measure(Canvas { _, _ in }, .unspecified) == Size3D(width: 10, height: 10))
        #expect(measure(Canvas { _, _ in }, ProposedViewSize(width: 9, height: 7)) == Size3D(width: 9, height: 7))

        nonisolated(unsafe) var seen: Size3D?
        _ = displayList(of: Canvas { _, size in seen = size }, size: Size3D(width: 30, height: 20))
        #expect(seen == Size3D(width: 30, height: 20))
    }

    @Test func `a canvas passes opaque and color mode to its renderer`() {
        nonisolated(unsafe) var seen: (Bool, ColorRenderingMode)?
        let canvas = Canvas(opaque: true, colorMode: .linear, rendersAsynchronously: true) { context, _ in
            seen = (context.environment.canvasIsOpaque, context.environment.canvasColorMode)
        }
        _ = displayList(of: canvas, size: Size3D(width: 4, height: 4))
        #expect(seen?.0 == true)
        #expect(seen?.1 == .linear)
    }
}
