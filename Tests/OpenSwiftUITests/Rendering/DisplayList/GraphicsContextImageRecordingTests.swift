//
// GraphicsContextImageRecordingTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@MainActor
@Suite("GraphicsContextImageRecording")
struct GraphicsContextImageRecordingTests {
    static let pixels = GraphicsImage(width: 2, height: 2, scale: 2, pixels: [UInt8](repeating: 255, count: 16))
    static var image: Image { Image(graphicsImage: pixels) }
    static let size = Size3D(width: 100, height: 100)

    static func record(_ body: (inout GraphicsContext) -> Void) -> DisplayList {
        GraphicsContext.record(size: size, body)
    }

    static func imageContent(_ list: DisplayList) -> (GraphicsImage, ImageDrawing)? {
        guard case let .image(i, d)? = Node.chain(list).content else { return nil }
        return (i, d)
    }

    @Test func `resolved image exposes size baseline and shading`() {
        let context = GraphicsContext(storage: .init(), environment: EnvironmentValues(), size: Self.size)
        let plain = context.resolve(Self.image)
        #expect(plain.size == Size3D(width: 1, height: 1)) // 2 px at scale 2
        #expect(plain.baseline == 0 && plain.shading == nil && plain.resolved?.image === Self.pixels)
        let template = context.resolve(Self.image.renderingMode(.template))
        #expect(template.shading != nil)
        #expect(context.resolve(Image(systemName: "star")).size == .zero)
    }

    @Test func `draw in records an image item`() throws {
        let rect = Rect3D(x: 10, y: 20, width: 30, height: 40)
        let list = Self.record { $0.draw(Self.image.resizable(), in: rect) }
        let item = try #require(list.items.first)
        #expect(item.frame == rect)
        let (image, drawing) = try #require(Self.imageContent(list))
        #expect(image === Self.pixels && drawing.destination == rect)
    }

    @Test func `resolved images record with the canonical effects`() {
        let list = Self.record { context in
            context.translateBy(x: 5, y: 0)
            context.opacity = 0.5
            context.blendMode = .multiply
            let resolved = context.resolve(Self.image)
            context.draw(resolved, in: Rect3D(x: 0, y: 0, width: 10, height: 10))
        }
        #expect(Node.chain(list).effects == [.blendMode(.multiply), .opacity(0.5), .transform(.translation(x: 5, y: 0))])
    }

    @Test func `draw at anchors the image`() throws {
        let list = Self.record { $0.draw(Self.image, at: Point3D(x: 50, y: 50), anchor: .center) }
        let (_, drawing) = try #require(Self.imageContent(list))
        #expect(drawing.destination == Rect3D(x: 49.5, y: 49.5, width: 1, height: 1))
        let topLeft = Self.record { $0.draw(Self.image, at: Point3D(x: 10, y: 10), anchor: .topLeading) }
        #expect(try #require(Self.imageContent(topLeft)).1.destination == Rect3D(x: 10, y: 10, width: 1, height: 1))
    }

    @Test func `template images carry the foreground tint`() throws {
        var env = EnvironmentValues()
        env.foregroundStyle = AnyShapeStyle(Color.red)
        let list = GraphicsContext.record(size: Self.size, environment: env) { $0.draw(Self.image.renderingMode(.template), in: Rect3D(x: 0, y: 0, width: 4, height: 4)) }
        let drawing = try #require(Self.imageContent(list)).1
        #expect(drawing.isTemplate && drawing.tint == .color(Color.red.resolve(in: env)))
    }

    @Test func `empty or degenerate draws record nothing`() {
        let list = Self.record {
            $0.draw(Image(systemName: "star"), in: Rect3D(x: 0, y: 0, width: 4, height: 4))
            $0.draw(Self.image, in: Rect3D(x: 0, y: 0, width: 0, height: 4))
            $0.draw(Self.image, in: Rect3D(x: .nan, y: 0, width: 4, height: 4))
            $0.draw(Image(graphicsImage: .empty()), in: Rect3D(x: 0, y: 0, width: 4, height: 4))
        }
        #expect(list.items.isEmpty)
    }

    @Test func `image content compares by image identity`() {
        let a = DisplayList.Content.Value.image(Self.pixels, ImageDrawing(destination: .zero))
        #expect(a == .image(Self.pixels, ImageDrawing(destination: .zero)))
        let other = GraphicsImage(width: 2, height: 2, pixels: [UInt8](repeating: 255, count: 16))
        #expect(a != .image(other, ImageDrawing(destination: .zero)))
    }
}
