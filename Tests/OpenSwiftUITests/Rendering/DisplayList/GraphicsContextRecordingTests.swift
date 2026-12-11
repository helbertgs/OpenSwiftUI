//
// GraphicsContextRecordingTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import OpenSpatial
@testable import OpenSwiftUI
import Testing

/// Shorthand for the shape of a recorded tree.
enum Node: Equatable {
    case content(DisplayList.Content.Value)
    case effect(DisplayList.Effect, [Node])

    /// The effect chain above the first content of a single-item list, outer first.
    static func chain(_ list: DisplayList) -> (effects: [DisplayList.Effect], content: DisplayList.Content.Value?) {
        var effects: [DisplayList.Effect] = []
        var current = list
        while let item = current.items.first {
            switch item.value {
            case let .effect(e, sub): effects.append(e); current = sub
            case let .content(c): return (effects, c.value)
            case .empty: return (effects, nil)
            }
        }
        return (effects, nil)
    }
}

extension DisplayList.Content.Value {
    var shape: (Path, GraphicsContext.ResolvedShading, PathDrawingStyle)? {
        if case let .shape(p, s, d) = self { return (p, s, d) }
        return nil
    }
}

@Suite("GraphicsContextRecording")
struct GraphicsContextRecordingTests {
    static let size = Size3D(width: 100, height: 100)
    static let square = Path(Rect3D(x: 10, y: 20, width: 30, height: 40))

    static func record(_ body: (inout GraphicsContext) -> Void) -> DisplayList {
        GraphicsContext.record(size: size, body)
    }

    // MARK: US-044

    @Test func `one fill gives one item`() throws {
        let list = Self.record { $0.fill(Self.square, with: .color(.red)) }
        #expect(list.items.count == 1)
        let item = try #require(list.items.first)
        #expect(item.frame == Rect3D(x: 10, y: 20, width: 30, height: 40))
        guard case let .content(content) = item.value, case let .shape(path, shading, style) = content.value else {
            Issue.record("expected shape content"); return
        }
        #expect(path == Self.square)
        #expect(shading == .color(Color.red.resolve(in: EnvironmentValues())))
        #expect(style == .fill(FillStyle()))
    }

    @Test func `fills keep their order`() {
        let a = Path(Rect3D(x: 0, y: 0, width: 1, height: 1))
        let b = Path(Rect3D(x: 5, y: 5, width: 1, height: 1))
        let list = Self.record {
            $0.fill(a, with: .color(.red))
            $0.fill(b, with: .color(.blue))
        }
        let paths = list.items.compactMap { item -> Path? in
            if case let .content(c) = item.value, case let .shape(p, _, _) = c.value { return p }
            return nil
        }
        #expect(paths == [a, b])
    }

    @Test func `copies share the recorder`() {
        let list = Self.record { context in
            let copy = context
            copy.fill(Self.square, with: .color(.red))
            context.fill(Self.square, with: .color(.blue))
        }
        #expect(list.items.count == 2)
    }

    @Test func `empty and non finite paths record nothing`() {
        var bad = Path()
        bad.move(to: Point3D(x: .nan, y: 0))
        bad.addLine(to: Point3D(x: 1, y: 1))
        var infinite = Path()
        infinite.move(to: Point3D(x: 0, y: 0))
        infinite.addLine(to: Point3D(x: .infinity, y: 1))
        let list = Self.record {
            $0.fill(Path(), with: .color(.red))
            $0.fill(bad, with: .color(.red))
            $0.fill(infinite, with: .color(.red))
            $0.stroke(Path(), with: .color(.red))
        }
        #expect(list.items.isEmpty)
    }

    @Test func `fill resolves the shading against the path bounds`() {
        let list = Self.record {
            $0.fill(Self.square, with: .style(LinearGradient(colors: [.red, .blue], startPoint: .leading, endPoint: .trailing)))
        }
        guard let (_, shading, _) = Node.chain(list).content?.shape, case let .gradient(_, geometry, _) = shading else {
            Issue.record("expected a gradient"); return
        }
        #expect(geometry == .axial(Point3D(x: 10, y: 40), Point3D(x: 40, y: 40)))
    }

    // MARK: US-045

    @Test func `stroke records the style and outlined frame`() throws {
        let line = Path { $0.move(to: Point3D(x: 0, y: 10)); $0.addLine(to: Point3D(x: 20, y: 10)) }
        let list = Self.record { $0.stroke(line, with: .color(.red), lineWidth: 4) }
        let item = try #require(list.items.first)
        #expect(item.frame == line.strokedPath(StrokeStyle(lineWidth: 4)).boundingRect)
        let (path, _, style) = try #require(Node.chain(list).content?.shape)
        #expect(path == line)
        #expect(style == .stroke(StrokeStyle(lineWidth: 4)))
    }

    @Test func `stroke under non uniform scale keeps the original width`() throws {
        let list = Self.record {
            $0.scaleBy(x: 2, y: 1)
            $0.stroke(Self.square, with: .color(.red), style: StrokeStyle(lineWidth: 3))
        }
        let chain = Node.chain(list)
        #expect(chain.effects == [.transform(.scale(x: 2, y: 1))])
        #expect(try #require(chain.content?.shape).2 == .stroke(StrokeStyle(lineWidth: 3)))
    }

    @Test func `invalid stroke input is rejected or repaired`() throws {
        let list = Self.record {
            $0.stroke(Self.square, with: .color(.red), lineWidth: -1)
            $0.stroke(Self.square, with: .color(.red), lineWidth: .nan)
            $0.stroke(Self.square, with: .color(.red), style: StrokeStyle(lineWidth: 1, miterLimit: -2))
            $0.stroke(Self.square, with: .color(.red), style: StrokeStyle(lineWidth: 1, miterLimit: .infinity))
        }
        #expect(list.items.isEmpty)
        for dash in [[-1.0, 2], [0, 0], [.nan, 1], [.infinity]] as [[Double]] {
            let repaired = Self.record { $0.stroke(Self.square, with: .color(.red), style: StrokeStyle(lineWidth: 1, dash: dash, dashPhase: 3)) }
            let style = try #require(Node.chain(repaired).content?.shape).2
            #expect(style == .stroke(StrokeStyle(lineWidth: 1)))
        }
        let valid = Self.record { $0.stroke(Self.square, with: .color(.red), style: StrokeStyle(lineWidth: 1, dash: [2, 1], dashPhase: 1)) }
        #expect(try #require(Node.chain(valid).content?.shape).2 == .stroke(StrokeStyle(lineWidth: 1, dash: [2, 1], dashPhase: 1)))
    }

    // MARK: US-046

    @Test func `transforms compose like concatenate`() {
        var context = GraphicsContext(storage: .init(), environment: EnvironmentValues(), size: Self.size)
        let before = context
        context.translateBy(x: 10, y: 0)
        context.scaleBy(x: 2, y: 2)
        let mapped = context.transform.apply(to: Point3D(x: 1, y: 0))
        #expect(mapped.x == 12 && mapped.y == 0)
        #expect(before.transform == .identity)
    }

    @Test func `positive rotation is clockwise on screen`() {
        var context = GraphicsContext(storage: .init(), environment: EnvironmentValues(), size: Self.size)
        context.rotate(by: Angle2D(degrees: 90))
        let p = context.transform.apply(to: Point3D(x: 1, y: 0))
        #expect(abs(p.x) < 1e-12 && abs(p.y - 1) < 1e-12) // +x turns toward +y, which is down
    }

    @Test func `transform is settable and concatenate applies the matrix first`() {
        var context = GraphicsContext(storage: .init(), environment: EnvironmentValues(), size: Self.size)
        context.transform = .translation(x: 5, y: 5)
        context.concatenate(.scale(x: 3, y: 3))
        let p = context.transform.apply(to: Point3D(x: 1, y: 1))
        #expect(p.x == 8 && p.y == 8)
    }

    @Test func `recorded transform wraps the content`() {
        let list = Self.record {
            $0.translateBy(x: 10, y: 0)
            $0.fill(Self.square, with: .color(.red))
        }
        let item = list.items[0]
        #expect(Node.chain(list).effects == [.transform(.translation(x: 10, y: 0))])
        #expect(item.frame == Rect3D(x: 20, y: 20, width: 30, height: 40)) // frames live in the parent space
    }

    // MARK: US-047

    @Test func `opacity and blend wrap in canonical order`() {
        let list = Self.record {
            $0.opacity = 0.5
            $0.blendMode = .multiply
            $0.fill(Self.square, with: .color(.red))
        }
        #expect(Node.chain(list).effects == [.blendMode(.multiply), .opacity(0.5)])
    }

    @Test func `defaults record no effects`() {
        let list = Self.record { $0.fill(Self.square, with: .color(.red)) }
        #expect(Node.chain(list).effects.isEmpty)
    }

    @Test func `opacity is clamped`() {
        var context = GraphicsContext(storage: .init(), environment: EnvironmentValues(), size: Self.size)
        context.opacity = 3
        #expect(context.opacity == 1)
        context.opacity = -1
        #expect(context.opacity == 0)
        context.opacity = 0.25
        context.opacity = .nan
        #expect(context.opacity == 0.25)
    }

    // MARK: US-048

    @Test func `nested clips wrap in push order`() {
        let outer = Path(Rect3D(x: 0, y: 0, width: 50, height: 50))
        let inner = Path(Rect3D(x: 20, y: 20, width: 50, height: 50))
        let list = Self.record {
            $0.clip(to: outer)
            $0.clip(to: inner, options: .inverse)
            $0.fill(Self.square, with: .color(.red))
        }
        #expect(Node.chain(list).effects == [.clip(outer, FillStyle(), []), .clip(inner, FillStyle(), .inverse)])
    }

    @Test func `clip paths are stored in root space`() {
        let list = Self.record {
            $0.translateBy(x: 10, y: 10)
            $0.clip(to: Path(Rect3D(x: 0, y: 0, width: 5, height: 5)))
            $0.fill(Self.square, with: .color(.red))
        }
        #expect(Node.chain(list).effects.first == .clip(Path(Rect3D(x: 10, y: 10, width: 5, height: 5)), FillStyle(), []))
    }

    @Test func `clip bounding rect is the intersection`() {
        var context = GraphicsContext(storage: .init(), environment: EnvironmentValues(), size: Self.size)
        #expect(context.clipBoundingRect == Rect3D(x: 0, y: 0, width: 100, height: 100))
        let untouched = context
        context.clip(to: Path(Rect3D(x: 0, y: 0, width: 60, height: 60)))
        context.clip(to: Path(Rect3D(x: 40, y: 30, width: 60, height: 60)))
        #expect(context.clipBoundingRect == Rect3D(x: 40, y: 30, width: 20, height: 30))
        context.translateBy(x: 10, y: 10)
        #expect(context.clipBoundingRect == Rect3D(x: 30, y: 20, width: 20, height: 30))
        #expect(untouched.clipBoundingRect == Rect3D(x: 0, y: 0, width: 100, height: 100))
    }

    @Test func `disjoint clips and singular transforms give zero`() {
        var context = GraphicsContext(storage: .init(), environment: EnvironmentValues(), size: Self.size)
        context.clip(to: Path(Rect3D(x: 0, y: 0, width: 10, height: 10)))
        context.clip(to: Path(Rect3D(x: 50, y: 50, width: 10, height: 10)))
        #expect(context.clipBoundingRect.isEmpty2D)
        var singular = GraphicsContext(storage: .init(), environment: EnvironmentValues(), size: Self.size)
        singular.scaleBy(x: 0, y: 1)
        #expect(singular.clipBoundingRect == .zero)
    }

    @Test func `inverse clips do not shrink the bounds`() {
        var context = GraphicsContext(storage: .init(), environment: EnvironmentValues(), size: Self.size)
        context.clip(to: Path(Rect3D(x: 0, y: 0, width: 10, height: 10)), options: .inverse)
        #expect(context.clipBoundingRect == Rect3D(x: 0, y: 0, width: 100, height: 100))
    }

    // MARK: US-049

    @Test func `clip to layer wraps later draws in A mask`() throws {
        let circle = Path(ellipseIn: Rect3D(x: 0, y: 0, width: 20, height: 20))
        var recorded = DisplayList()
        let list = Self.record { context in
            context.clipToLayer(opacity: 0.5, options: .inverse) { $0.fill(circle, with: .color(.white)) }
            context.fill(Self.square, with: .color(.red))
            recorded = context.displayList
        }
        let effects = Node.chain(list).effects
        guard case let .mask(mask, options) = try #require(effects.first) else {
            Issue.record("expected a mask"); return
        }
        #expect(options == .inverse)
        #expect(Node.chain(mask).effects == [.opacity(0.5)])
        #expect(try #require(Node.chain(mask).content?.shape).0 == circle)
        #expect(recorded.items.count == 1) // the mask content is not drawn into the parent
    }

    // MARK: US-050

    @Test func `draw layer keeps the callers clip and starts fresh`() {
        let clip = Path(Rect3D(x: 0, y: 0, width: 50, height: 50))
        let list = Self.record { context in
            context.clip(to: clip)
            context.translateBy(x: 7, y: 0)
            context.drawLayer { layer in
                #expect(layer.transform == .identity)
                #expect(layer.clipBoundingRect == Rect3D(x: 0, y: 0, width: 100, height: 100))
                layer.fill(Self.square, with: .color(.red))
            }
        }
        let chain = Node.chain(list)
        // clip(caller) > transform(caller) > identity(layer) > content
        #expect(chain.effects == [.clip(clip, FillStyle(), []), .transform(.translation(x: 7, y: 0)), .identity])
        #expect(chain.content?.shape?.0 == Self.square)
    }

    @Test func `empty layers record nothing`() {
        let list = Self.record { $0.drawLayer { _ in } }
        #expect(list.items.isEmpty)
    }

    // MARK: US-051

    @Test func `filters wrap in order below the clips`() {
        let clip = Path(Rect3D(x: 0, y: 0, width: 50, height: 50))
        let shadow = GraphicsContext.Filter.shadow(color: .black, radius: 3, x: 1, y: 2)
        let blur = GraphicsContext.Filter.blur(radius: 2)
        let list = Self.record {
            $0.addFilter(shadow)
            $0.addFilter(blur, options: .linearColor)
            $0.clip(to: clip)
            $0.opacity = 0.5
            $0.fill(Self.square, with: .color(.red))
        }
        var blurWithOptions = blur
        blurWithOptions.filterOptions = .linearColor
        #expect(Node.chain(list).effects == [.clip(clip, FillStyle(), []), .filter(shadow), .filter(blurWithOptions), .opacity(0.5)])
    }

    @Test func `non finite filters are ignored`() {
        let list = Self.record {
            $0.addFilter(.blur(radius: .nan))
            $0.addFilter(.shadow(radius: 1, x: .infinity))
            $0.addFilter(.shadow(radius: .infinity))
            $0.fill(Self.square, with: .color(.red))
        }
        #expect(Node.chain(list).effects.isEmpty)
    }

    @Test func `filter factories are values with equality`() {
        #expect(GraphicsContext.Filter.blur(radius: 2) == .blur(radius: 2))
        #expect(GraphicsContext.Filter.blur(radius: 2) != .blur(radius: 3))
        #expect(GraphicsContext.Filter.colorInvert == .colorInvert)
        #expect(GraphicsContext.Filter.grayscale(1).isFinite)
        #expect(!GraphicsContext.Filter.hueRotation(Angle2D(radians: .nan)).isFinite)
        #expect(!GraphicsContext.Filter.saturation(.nan).isFinite)
        #expect(GraphicsContext.Filter.brightness(0.1).isFinite && GraphicsContext.Filter.contrast(2).isFinite)
        #expect(GraphicsContext.Filter.colorMultiply(.red).isFinite)
    }

    @Test func `copies do not share filters or clips`() {
        var a = GraphicsContext(storage: .init(), environment: EnvironmentValues(), size: Self.size)
        var b = a
        a.addFilter(.blur(radius: 1))
        b.clip(to: Self.square)
        #expect(a.filters.count == 1 && a.clipStack.isEmpty)
        #expect(b.filters.isEmpty && b.clipStack.count == 1)
    }
}

// MARK: - US-052: determinism and the OCG test mapping

extension DisplayList {
    /// The list with every version, seed and identity zeroed, so two recordings of the same drawing compare equal.
    func normalized() -> DisplayList {
        DisplayList(items: items.map { $0.normalized() })
    }
}

extension DisplayList.Item {
    func normalized() -> DisplayList.Item {
        let zeroVersion = DisplayList.Version(value: 0)
        let newValue: Value
        switch value {
        case .empty: newValue = .empty
        case let .content(c): newValue = .content(DisplayList.Content(c.value, seed: zeroVersion))
        case let .effect(e, list):
            let effect: DisplayList.Effect = if case let .mask(m, o) = e { .mask(m.normalized(), o) } else { e }
            newValue = .effect(effect, list.normalized())
        }
        return DisplayList.Item(frame: frame, version: zeroVersion, identity: .init(value: 0), value: newValue)
    }
}

/// Mapping of the OpenCoreGraphics command-level tests onto display-list expectations:
///
/// - `DrawCommandTests`, fill/stroke/gradient cases: covered by `oneFillGivesOneItem`, `strokeRecordsTheStyleAndOutlinedFrame` and the gradient fill test.
/// - `CGContextCommandTests` clip/transform/blend cases: covered by the US-046 to US-048 tests above.
/// - `CGContextShadowCommandsTests`: covered by the filter tests (US-051).
/// - `CGContextStrokeScaleTests`, `CGContextEllipticalPenTests`: record-level part in `strokeUnderNonUniformScaleKeepsTheOriginalWidth`.
/// - `CGContextInputValidationTests`: `invalidStrokeInputIsRejectedOrRepaired`, `nonFiniteFiltersAreIgnored`.
/// - `CGContextDefaultStateTests`: `defaultsRecordNoEffects`.
/// - Skipped: OCG path-construction API on the context (`beginPath`, `move`, `addLine`): not ported, `Path` is a value.
/// - Skipped: `saveGState` / `restoreGState`: not ported, copying the context value is the equivalent.
/// - Skipped: `drawImage` and `showGlyphs` commands: arrive with images (US-077) and text (US-090).
/// - Skipped: `resetClip`: SwiftUI has no equivalent; a clip lives as long as its context copy.
@Suite("RecordingDeterminism")
struct RecordingDeterminismTests {
    static func scene(_ context: inout GraphicsContext) {
        context.translateBy(x: 5, y: 5)
        context.opacity = 0.5
        context.blendMode = .screen
        context.clip(to: Path(Rect3D(x: 0, y: 0, width: 50, height: 50)))
        context.addFilter(.blur(radius: 2))
        context.fill(Path(ellipseIn: Rect3D(x: 0, y: 0, width: 20, height: 20)), with: .color(.red))
        context.stroke(Path(Rect3D(x: 1, y: 1, width: 8, height: 8)), with: .style(LinearGradient(colors: [.red, .blue], startPoint: .top, endPoint: .bottom)), lineWidth: 2)
        context.clipToLayer { $0.fill(Path(Rect3D(x: 0, y: 0, width: 4, height: 4)), with: .color(.white)) }
        context.drawLayer { $0.fill(Path(Rect3D(x: 0, y: 0, width: 4, height: 4)), with: .foreground) }
    }

    @Test func `same sequence records equal trees once normalized`() {
        let a = GraphicsContext.record(size: Size3D(width: 100, height: 100), Self.scene)
        let b = GraphicsContext.record(size: Size3D(width: 100, height: 100), Self.scene)
        #expect(!a.items.isEmpty)
        #expect(a != b) // fresh versions and identities differ
        #expect(a.normalized() == b.normalized())
    }

    @Test func `normalized zeroes nested stamps`() {
        let list = GraphicsContext.record(size: Size3D(width: 10, height: 10)) {
            $0.opacity = 0.5
            $0.fill(Path(Rect3D(x: 0, y: 0, width: 1, height: 1)), with: .color(.red))
        }
        let item = list.normalized().items[0]
        #expect(item.version.value == 0 && item.identity.value == 0)
        guard case let .effect(_, inner) = item.value else { Issue.record("expected effect"); return }
        #expect(inner.items[0].version.value == 0)
    }
}
