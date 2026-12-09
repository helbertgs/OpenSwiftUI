//
// ImageRendererTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenCombine
import OpenSpatial
import Testing
@testable import OpenSwiftUI

/// Counts the `objectWillChange` events of a renderer.
@MainActor
final class ChangeCounter {
    private(set) var count = 0
    private var subscription: AnyCancellable?

    init<Content: View>(_ renderer: ImageRenderer<Content>) {
        subscription = renderer.objectWillChange.sink { [unowned self] in count += 1 }
    }
}

/// Pure sRGB colors, whose 8-bit values are exact (the named colors are SwiftUI's palette).
private let pureRed = Color(.sRGB, red: 1, green: 0, blue: 0)
private let pureBlue = Color(.sRGB, red: 0, green: 0, blue: 1)

@MainActor @Suite("ImageRenderer")
struct ImageRendererTests {

    private func pixels<Content: View>(_ renderer: ImageRenderer<Content>) throws -> GraphicsImage {
        let image = try #require(renderer.image)
        return try #require(image.resolve(in: EnvironmentValues())?.image)
    }

    private func red() -> Pixel { Pixel(red: 255, green: 0, blue: 0, alpha: 255) }

    // MARK: - Rasterizing

    @Test func aFramedColorGivesRedPixelsAtScaleTwo() throws {
        let renderer = ImageRenderer(content: pureRed.frame(width: 4, height: 4))
        renderer.scale = 2

        let image = try pixels(renderer)

        #expect(image.width == 8 && image.height == 8)
        #expect(image.scale == 2)
        for y in 0..<8 {
            for x in 0..<8 {
                #expect(image.pixel(x: x, y: y) == red())
            }
        }
    }

    @Test func theLiteralExampleGivesAUniformEightByEightImage() throws {
        let renderer = ImageRenderer(content: Color.red.frame(width: 4, height: 4))
        renderer.scale = 2

        let image = try pixels(renderer)

        #expect(image.width == 8 && image.height == 8)
        let first = image.pixel(x: 0, y: 0)
        #expect(first?.alpha == 255 && first?.red ?? 0 > 200)
        #expect((0..<8).allSatisfy { y in (0..<8).allSatisfy { x in image.pixel(x: x, y: y) == first } })
    }

    @Test func theDefaultScaleIsOne() throws {
        let image = try pixels(ImageRenderer(content: pureRed.frame(width: 4, height: 3)))
        #expect(image.width == 4 && image.height == 3)
    }

    @Test func anOpaqueRendererFillsWithBlackBehindTransparentContent() throws {
        let renderer = ImageRenderer(content: pureRed.frame(width: 2, height: 2).padding(1))
        let clear = try pixels(renderer)
        #expect(clear.pixel(x: 0, y: 0)?.alpha == 0)
        #expect(clear.pixel(x: 1, y: 1) == red())

        renderer.isOpaque = true
        let opaque = try pixels(renderer)
        #expect(opaque.pixel(x: 0, y: 0) == Pixel(red: 0, green: 0, blue: 0, alpha: 255))
        #expect(opaque.isOpaque)
    }

    @Test func theProposedSizeIsGivenToTheContent() throws {
        let renderer = ImageRenderer(content: pureRed)
        // A color is 10 x 10 when nothing is proposed, and takes what it is offered otherwise.
        #expect(try pixels(renderer).width == 10)
        renderer.proposedSize = ProposedViewSize(width: 6, height: 3)
        let image = try pixels(renderer)
        #expect(image.width == 6 && image.height == 3)
    }

    @Test func eachReadRasterizesAgain() throws {
        let renderer = ImageRenderer(content: pureRed.frame(width: 2, height: 2))
        let first = try pixels(renderer)
        let second = try pixels(renderer)
        #expect(first !== second)
        #expect(first.pixels == second.pixels)
    }

    @Test func aViewWithNoSizeGivesNoImage() {
        #expect(ImageRenderer(content: EmptyView()).image == nil)
        #expect(ImageRenderer(content: pureRed.frame(width: 0, height: 4)).image == nil)
    }

    @Test func changingTheContentChangesTheImage() throws {
        let renderer = ImageRenderer(content: pureRed.frame(width: 2, height: 2))
        #expect(try pixels(renderer).pixel(x: 0, y: 0) == red())

        renderer.content = pureBlue.frame(width: 3, height: 3)
        let image = try pixels(renderer)

        #expect(image.width == 3)
        #expect(image.pixel(x: 0, y: 0) == Pixel(red: 0, green: 0, blue: 255, alpha: 255))
    }

    // MARK: - objectWillChange

    @Test func settingTheScaleSendsObjectWillChangeOnce() {
        let renderer = ImageRenderer(content: pureRed.frame(width: 4, height: 4))
        let counter = ChangeCounter(renderer)

        renderer.scale = 2

        #expect(counter.count == 1)
    }

    @Test func eachPropertySendsOncePerChange() {
        let renderer = ImageRenderer(content: pureRed.frame(width: 4, height: 4))
        let counter = ChangeCounter(renderer)

        renderer.proposedSize = ProposedViewSize(width: 5, height: 5)
        #expect(counter.count == 1)
        renderer.isOpaque = true
        #expect(counter.count == 2)
        renderer.colorMode = .linear
        #expect(counter.count == 3)
        renderer.content = pureBlue.frame(width: 4, height: 4)
        #expect(counter.count == 4)
    }

    @Test func settingTheSameValueSendsNothing() {
        let renderer = ImageRenderer(content: pureRed.frame(width: 4, height: 4))
        let counter = ChangeCounter(renderer)

        renderer.scale = 1
        renderer.isOpaque = false

        #expect(counter.count == 0)
    }

    @Test func readingTheImageDoesNotSendObjectWillChange() throws {
        let renderer = ImageRenderer(content: pureRed.frame(width: 4, height: 4))
        let counter = ChangeCounter(renderer)

        _ = try pixels(renderer)
        _ = try pixels(renderer)

        #expect(counter.count == 0)
    }

    @Test func invalidatingTheContentGraphSendsObjectWillChangeOnce() throws {
        let renderer = ImageRenderer(content: pureRed.frame(width: 4, height: 4))
        _ = try pixels(renderer)
        let counter = ChangeCounter(renderer)

        // Something inside the graph changes by itself (a state of the content).
        renderer.viewGraph.graph.onNeedsUpdate?()
        renderer.viewGraph.graph.onNeedsUpdate?()
        #expect(counter.count == 1)

        // Once the image was read, the next invalidation counts again.
        _ = try pixels(renderer)
        renderer.viewGraph.graph.onNeedsUpdate?()
        #expect(counter.count == 2)
    }

    @Test func theRendererOwnsAHostWithTheGraph() throws {
        let renderer = ImageRenderer(content: pureRed.frame(width: 4, height: 4))
        _ = try pixels(renderer)

        #expect(renderer.viewGraph.rendererHost is ImageRendererHost)
    }

    // MARK: - render(rasterizationScale:renderer:)

    @Test func theClosureReceivesTheSizeOfTheView() {
        let renderer = ImageRenderer(content: pureRed.frame(width: 30, height: 20))
        var received: Size3D?

        renderer.render { size, _ in received = size }

        #expect(received == Size3D(width: 30, height: 20))
    }

    @Test func theRecordedListIsTheDisplayListInALayer() throws {
        let view = ZStack {
            pureRed.frame(width: 30, height: 20)
            Circle().frame(width: 10, height: 10)
        }
        let renderer = ImageRenderer(content: view)
        var recorded: DisplayList?

        renderer.render { size, draw in
            recorded = GraphicsContext.record(size: size) { context in draw(context) }
        }

        let expected = displayList(of: view, size: Size3D(width: 30, height: 20))
        let list = try #require(recorded)
        #expect(list.items.count == 1)
        guard case .effect(.identity, let layer) = list.items[0].value else {
            Issue.record("expected the view's list wrapped in a layer")
            return
        }
        #expect(layer.isEquivalent(to: expected))
        #expect(list.items[0].frame == Rect3D(x: 0, y: 0, width: 30, height: 20))
    }

    @Test func theContentStaysVector() throws {
        let renderer = ImageRenderer(content: Circle().frame(width: 10, height: 10))
        var recorded: DisplayList?

        renderer.render { size, draw in
            recorded = GraphicsContext.record(size: size) { draw($0) }
        }

        let shapes = try #require(recorded).leaves.filter { if case .shape = $0.value { true } else { false } }
        #expect(shapes.count == 1)
    }

    @Test func theContextEffectsWrapTheLayer() throws {
        let renderer = ImageRenderer(content: pureRed.frame(width: 10, height: 10))
        var recorded: DisplayList?

        renderer.render { size, draw in
            recorded = GraphicsContext.record(size: size) { context in
                context.opacity = 0.5
                draw(context)
            }
        }

        guard case .effect(.opacity(0.5), let inner) = try #require(recorded).items[0].value else {
            Issue.record("expected the layer under the context's opacity")
            return
        }
        #expect(inner.items.count == 1)
    }

    @Test func aViewWithNoSizeCallsTheClosureWithAZeroSize() {
        let renderer = ImageRenderer(content: EmptyView())
        var received: Size3D?
        var recorded: DisplayList?

        renderer.render { size, draw in
            received = size
            recorded = GraphicsContext.record(size: size) { draw($0) }
        }

        #expect(received == .zero)
        #expect(recorded?.items.isEmpty == true)
    }

    @Test func theRasterizationScaleIsIgnored() {
        let renderer = ImageRenderer(content: pureRed.frame(width: 10, height: 10))
        var sizes: [Size3D] = []

        renderer.render(rasterizationScale: 3) { size, _ in sizes.append(size) }

        #expect(sizes == [Size3D(width: 10, height: 10)])
    }
}
