//
// TransformedShapeTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@MainActor @Suite("TransformedShape")
struct TransformedShapeTests {
    static let rect = Rect3D(x: 0, y: 0, width: 100, height: 50)

    static func expect(_ path: Path, _ x: Double, _ y: Double, _ w: Double, _ h: Double, sourceLocation: Testing.SourceLocation = #_sourceLocation) {
        let b = path.boundingRect
        #expect(
            abs(b.minX - x) < 1e-9 && abs(b.minY - y) < 1e-9 && abs(b.size.width - w) < 1e-9 && abs(b.size.height - h) < 1e-9,
            "got \(b)", sourceLocation: sourceLocation,
        )
    }

    @Test func `rotation around the center`() {
        let path = Rectangle().rotation(Angle2D(degrees: 90)).path(in: Self.rect)
        Self.expect(path, 25, -25, 50, 100)
    }

    @Test func `rotation around another anchor`() {
        let path = Rectangle().rotation(Angle2D(degrees: 90), anchor: .topLeading).path(in: Self.rect)
        Self.expect(path, -50, 0, 50, 100)
    }

    @Test func offset() {
        Self.expect(Rectangle().offset(x: 10, y: -5).path(in: Self.rect), 10, -5, 100, 50)
        Self.expect(Rectangle().offset(Size3D(width: 1, height: 2)).path(in: Self.rect), 1, 2, 100, 50)
        Self.expect(Rectangle().offset(Point3D(x: 3, y: 4)).path(in: Self.rect), 3, 4, 100, 50)
    }

    @Test func `scale around the center keeps the center`() {
        let path = Rectangle().scale(x: 0.5, y: 2).path(in: Self.rect)
        Self.expect(path, 25, -25, 50, 100)
        Self.expect(Rectangle().scale(2).path(in: Self.rect), -50, -25, 200, 100)
    }

    @Test func `scale around the origin`() {
        Self.expect(Rectangle().scale(2, anchor: .topLeading).path(in: Self.rect), 0, 0, 200, 100)
    }

    @Test func `transform is applied about the origin`() {
        let t = AffineTransform3D.scale(x: 2, y: 2).concatenating(.translation(x: 10, y: 0))
        Self.expect(Rectangle().transform(t).path(in: Self.rect), 10, 0, 200, 100)
    }

    @Test func `transforms compose`() {
        let shape = Rectangle().offset(x: 10, y: 0).rotation(Angle2D(degrees: 90), anchor: .topLeading)
        Self.expect(shape.path(in: Self.rect), -50, 10, 50, 100)
    }

    @Test func `any shape forwards path and keeps the role`() {
        let stroked = AnyShape(_StrokedShape(shape: Circle(), style: StrokeStyle()))
        #expect(stroked.wrappedRole == .stroke)
        #expect(AnyShape(Circle()).wrappedRole == .fill)
        #expect(AnyShape(Circle()).path(in: Self.rect) == Circle().path(in: Self.rect))
        #expect(AnyShape(Rectangle().scale(2)).path(in: Self.rect) == Rectangle().scale(2).path(in: Self.rect))
        #expect(!AnyShape(Rectangle()).path(in: Self.rect).isEmpty)
    }
}
