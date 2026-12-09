//
// EffectModifierTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
import Testing
@testable import OpenSwiftUI

@MainActor @Suite("EffectModifier")
struct EffectModifierTests {

    private let ten = Size3D(width: 10, height: 10)

    /// The effect of the only item of `list`, the item, and the list inside it.
    private func onlyEffect(_ list: DisplayList) throws -> (effect: DisplayList.Effect, item: DisplayList.Item, inner: DisplayList) {
        let item = try #require(list.items.count == 1 ? list.items[0] : nil)
        guard case .effect(let effect, let inner) = item.value else {
            throw EffectExpected()
        }
        return (effect, item, inner)
    }

    // MARK: - Opacity, blend, groups

    @Test func opacityWrapsTheContent() throws {
        let list = displayList(of: FixedBox(10, 10).opacity(0.5), size: ten)
        let (effect, item, inner) = try onlyEffect(list)
        #expect(effect == .opacity(0.5))
        #expect(item.frame == Rect3D(x: 0, y: 0, width: 10, height: 10))
        #expect(inner.colorFrames == [[0, 0, 10, 10]])
    }

    @Test func blendModeWrapsTheContent() throws {
        let (effect, _, inner) = try onlyEffect(displayList(of: FixedBox(10, 10).blendMode(.multiply), size: ten))
        #expect(effect == .blendMode(.multiply))
        #expect(inner.colorFrames == [[0, 0, 10, 10]])
    }

    @Test func compositingGroupWrapsTheContent() throws {
        let (effect, _, inner) = try onlyEffect(displayList(of: FixedBox(10, 10).compositingGroup(), size: ten))
        #expect(effect == .compositingGroup)
        #expect(inner.colorFrames == [[0, 0, 10, 10]])
    }

    @Test func drawingGroupIsTheSameAsACompositingGroup() throws {
        let drawing = displayList(of: FixedBox(10, 10).drawingGroup(opaque: true, colorMode: .linear), size: ten)
        let compositing = displayList(of: FixedBox(10, 10).compositingGroup(), size: ten)
        #expect(drawing.isEquivalent(to: compositing))
    }

    @Test func effectsKeepTheLayoutOfTheirContent() {
        #expect(measure(FixedBox(10, 20).opacity(0.5).blendMode(.screen).compositingGroup(), .unspecified) == Size3D(width: 10, height: 20))
    }

    @Test func effectsNestOutsideIn() throws {
        let list = displayList(of: FixedBox(10, 10).opacity(0.5).blendMode(.screen), size: ten)
        let (outer, _, middle) = try onlyEffect(list)
        #expect(outer == .blendMode(.screen))
        let (inner, _, _) = try onlyEffect(middle)
        #expect(inner == .opacity(0.5))
    }

    @Test func anEmptyContentRecordsNothing() {
        #expect(displayList(of: EmptyView().opacity(0.5), size: ten).items.isEmpty)
    }

    @Test func effectsFollowTheirValue() throws {
        struct Faded : View {
            var amount: Double
            var body: some View { FixedBox(10, 10).opacity(amount) }
        }
        let graph = ViewGraph(rootView: Faded(amount: 0.25), size: Size3D(width: 10, height: 10))
        let first = graph.displayList()
        #expect(try onlyEffect(first.0).effect == .opacity(0.25))
        graph.setRootView(Faded(amount: 0.75))
        let second = graph.displayList()
        #expect(try onlyEffect(second.0).effect == .opacity(0.75))
        #expect(second.1 != first.1)
    }

    // MARK: - Clip and mask

    @Test func clipShapeClipsToTheShapeInTheBounds() throws {
        let list = displayList(of: FixedBox(10, 10).clipShape(Circle()), size: Size3D(width: 30, height: 30))
        let (effect, item, inner) = try onlyEffect(list)
        guard case .clip(let path, let style, let options) = effect else {
            Issue.record("expected a clip")
            return
        }
        // The box is centered at (10, 10) in the 30 x 30 graph; the circle is inscribed in its bounds.
        let expected = Circle().path(in: Rect3D(x: 10, y: 10, width: 10, height: 10))
        #expect(path == expected)
        #expect(style == FillStyle())
        #expect(options == [])
        #expect(item.frame == Rect3D(x: 10, y: 10, width: 10, height: 10))
        #expect(inner.colorFrames == [[10, 10, 10, 10]])
    }

    @Test func clipShapeKeepsTheFillStyle() throws {
        let style = FillStyle(eoFill: true, antialiased: false)
        let (effect, _, _) = try onlyEffect(displayList(of: FixedBox(10, 10).clipShape(Rectangle(), style: style), size: ten))
        guard case .clip(_, let recorded, _) = effect else {
            Issue.record("expected a clip")
            return
        }
        #expect(recorded == style)
    }

    @Test func clippedClipsToTheBounds() throws {
        let (effect, item, _) = try onlyEffect(displayList(of: FixedBox(50, 50).frame(width: 10, height: 10).clipped(), size: ten))
        guard case .clip(let path, _, let options) = effect else {
            Issue.record("expected a clip")
            return
        }
        #expect(path == Path(Rect3D(x: 0, y: 0, width: 10, height: 10)))
        #expect(options == [])
        #expect(item.frame == Rect3D(x: 0, y: 0, width: 10, height: 10))
    }

    @Test func clippedCanBeAliased() throws {
        let (effect, _, _) = try onlyEffect(displayList(of: FixedBox(10, 10).clipped(antialiased: true), size: ten))
        guard case .clip(_, let style, _) = effect else {
            Issue.record("expected a clip")
            return
        }
        #expect(style == FillStyle(antialiased: true))
    }

    @Test func maskRecordsTheMaskListLaidOutInTheBounds() throws {
        let list = displayList(of: FixedBox(20, 20).mask { FixedBox(10, 10, color: .blue) }, size: Size3D(width: 20, height: 20))
        let (effect, _, inner) = try onlyEffect(list)
        guard case .mask(let mask, let options) = effect else {
            Issue.record("expected a mask")
            return
        }
        #expect(options == [])
        // The mask is centered in the 20 x 20 content.
        #expect(mask.colorFrames == [[5, 5, 10, 10]])
        #expect(inner.colorFrames == [[0, 0, 20, 20]])
    }

    @Test func maskAlignmentPlacesTheMask() throws {
        let list = displayList(of: FixedBox(20, 20).mask(alignment: .bottomTrailing) { FixedBox(10, 10, color: .blue) }, size: Size3D(width: 20, height: 20))
        let (effect, _, _) = try onlyEffect(list)
        guard case .mask(let mask, _) = effect else {
            Issue.record("expected a mask")
            return
        }
        #expect(mask.colorFrames == [[10, 10, 10, 10]])
    }

    @Test func aFlexibleMaskFillsTheContent() throws {
        let list = displayList(of: FixedBox(20, 30).mask { Color.black }, size: Size3D(width: 20, height: 30))
        guard case .mask(let mask, _) = try onlyEffect(list).effect else {
            Issue.record("expected a mask")
            return
        }
        #expect(mask.colorFrames == [[0, 0, 20, 30]])
    }

    // MARK: - Shadow and blur

    @Test func shadowUsesTheDefaultColor() throws {
        let list = displayList(of: FixedBox(10, 10).shadow(radius: 4, x: 2, y: 3), size: ten)
        let (effect, _, inner) = try onlyEffect(list)
        let expected = DisplayList.Effect.filter(.shadow(color: Color(.sRGBLinear, white: 0, opacity: 0.33), radius: 4, x: 2, y: 3))
        #expect(effect == expected)
        #expect(inner.colorFrames == [[0, 0, 10, 10]])
    }

    @Test func shadowTakesAColor() throws {
        let list = displayList(of: FixedBox(10, 10).shadow(color: .red, radius: 1), size: ten)
        #expect(try onlyEffect(list).effect == .filter(.shadow(color: .red, radius: 1, x: 0, y: 0)))
    }

    @Test func shadowFrameCoversTheShadow() throws {
        let item = try onlyEffect(displayList(of: FixedBox(10, 10).shadow(radius: 2, x: 20), size: ten)).item
        #expect(item.frame.minX <= 0 && item.frame.maxX >= 30 + 6)
    }

    @Test func blurRecordsAFilterAndIgnoresOpaque() throws {
        let plain = displayList(of: FixedBox(10, 10).blur(radius: 3), size: ten)
        let opaque = displayList(of: FixedBox(10, 10).blur(radius: 3, opaque: true), size: ten)
        #expect(try onlyEffect(plain).effect == .filter(.blur(radius: 3)))
        #expect(plain.isEquivalent(to: opaque))
    }

    @Test func blurDoesNotChangeTheLayout() {
        #expect(measure(FixedBox(10, 20).blur(radius: 5), .unspecified) == Size3D(width: 10, height: 20))
    }

    // MARK: - Transforms

    @Test func rotationAboutTheCenterMapsTheCorner() throws {
        let size = Size3D(width: 100, height: 50)
        let list = displayList(of: FixedBox(100, 50).rotationEffect(.degrees(90)), size: size)
        let (effect, _, _) = try onlyEffect(list)
        guard case .transform(let transform) = effect else {
            Issue.record("expected a transform")
            return
        }
        let corner = transform.apply(to: Point3D(x: 0, y: 0))
        #expect(abs(corner.x - 75) < 1e-9 && abs(corner.y - -25) < 1e-9)
        let center = transform.apply(to: Point3D(x: 50, y: 25))
        #expect(abs(center.x - 50) < 1e-9 && abs(center.y - 25) < 1e-9)
    }

    @Test func rotationAboutAnotherAnchor() throws {
        let list = displayList(of: FixedBox(100, 50).rotationEffect(.degrees(90), anchor: .topLeading), size: Size3D(width: 100, height: 50))
        guard case .transform(let transform) = try onlyEffect(list).effect else {
            Issue.record("expected a transform")
            return
        }
        let point = transform.apply(to: Point3D(x: 10, y: 0))
        #expect(abs(point.x - 0) < 1e-9 && abs(point.y - 10) < 1e-9)
    }

    @Test func scaleAboutTheCenter() throws {
        let list = displayList(of: FixedBox(10, 10).scaleEffect(2), size: ten)
        guard case .transform(let transform) = try onlyEffect(list).effect else {
            Issue.record("expected a transform")
            return
        }
        #expect(transform.apply(to: Point3D(x: 0, y: 0)) == Point3D(x: -5, y: -5))
        #expect(transform.apply(to: Point3D(x: 5, y: 5)) == Point3D(x: 5, y: 5))
    }

    @Test func scaleByEachAxisAndBySize() throws {
        let byAxis = displayList(of: FixedBox(10, 10).scaleEffect(x: 2, y: 3, anchor: .topLeading), size: ten)
        let bySize = displayList(of: FixedBox(10, 10).scaleEffect(Size3D(width: 2, height: 3), anchor: .topLeading), size: ten)
        guard case .transform(let transform) = try onlyEffect(byAxis).effect else {
            Issue.record("expected a transform")
            return
        }
        #expect(transform.apply(to: Point3D(x: 1, y: 1)) == Point3D(x: 2, y: 3))
        #expect(byAxis.isEquivalent(to: bySize))
    }

    @Test func transformEffectAppliesAboutTheOrigin() throws {
        let t = AffineTransform3D.translation(x: 4, y: 5)
        let list = displayList(of: FixedBox(10, 10).transformEffect(t), size: ten)
        guard case .transform(let transform) = try onlyEffect(list).effect else {
            Issue.record("expected a transform")
            return
        }
        #expect(transform.apply(to: Point3D(x: 1, y: 1)) == Point3D(x: 5, y: 6))
    }

    @Test func transformsDoNotChangeTheLayout() {
        #expect(measure(FixedBox(10, 20).rotationEffect(.degrees(90)).scaleEffect(3), .unspecified) == Size3D(width: 10, height: 20))
    }
}

struct EffectExpected : Swift.Error {}
