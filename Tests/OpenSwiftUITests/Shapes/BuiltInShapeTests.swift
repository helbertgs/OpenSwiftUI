//
// BuiltInShapeTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@MainActor @Suite("BuiltInShape")
struct BuiltInShapeTests {
    static let rect = Rect3D(x: 0, y: 0, width: 100, height: 50)

    static func bounds(_ path: Path) -> (Double, Double, Double, Double) {
        let b = path.boundingRect
        return (b.minX, b.minY, b.size.width, b.size.height)
    }

    static func expect(_ path: Path, _ x: Double, _ y: Double, _ w: Double, _ h: Double, sourceLocation: Testing.SourceLocation = #_sourceLocation) {
        let b = bounds(path)
        #expect(abs(b.0 - x) < 1e-9 && abs(b.1 - y) < 1e-9 && abs(b.2 - w) < 1e-9 && abs(b.3 - h) < 1e-9, "got \(b)", sourceLocation: sourceLocation)
    }

    @Test func rectangle() {
        #expect(Rectangle().path(in: Self.rect) == Path(Self.rect))
        Self.expect(Rectangle().path(in: Self.rect), 0, 0, 100, 50)
        Self.expect(Rectangle().inset(by: 5).path(in: Self.rect), 5, 5, 90, 40)
        Self.expect(Rectangle().inset(by: 5).inset(by: 3).path(in: Self.rect), 8, 8, 84, 34)
    }

    @Test func `rounded rectangle`() {
        let shape = RoundedRectangle(cornerRadius: 10)
        Self.expect(shape.path(in: Self.rect), 0, 0, 100, 50)
        #expect(shape.path(in: Self.rect) == Path(roundedRect: Self.rect, cornerRadius: 10))
        Self.expect(shape.inset(by: 4).path(in: Self.rect), 4, 4, 92, 42)
        // The radius shrinks with the inset, but never below zero.
        let inset = RoundedRectangle(cornerRadius: 10).inset(by: 4).path(in: Self.rect)
        #expect(inset == Path(roundedRect: Rect3D(x: 4, y: 4, width: 92, height: 42), cornerSize: Size3D(width: 6, height: 6)))
        let sharp = RoundedRectangle(cornerRadius: 3).inset(by: 8).path(in: Self.rect)
        #expect(sharp == Path(roundedRect: Rect3D(x: 8, y: 8, width: 84, height: 34), cornerSize: .zero))
        let sized = RoundedRectangle(cornerSize: Size3D(width: 20, height: 5)).path(in: Self.rect)
        #expect(sized == Path(roundedRect: Self.rect, cornerSize: Size3D(width: 20, height: 5)))
    }

    @Test func `circle is centered with the shorter side as diameter`() {
        Self.expect(Circle().path(in: Self.rect), 25, 0, 50, 50)
        Self.expect(Circle().path(in: Rect3D(x: 10, y: 10, width: 20, height: 60)), 10, 30, 20, 20)
        Self.expect(Circle().inset(by: 5).path(in: Self.rect), 30, 5, 40, 40)
    }

    @Test func ellipse() {
        Self.expect(Ellipse().path(in: Self.rect), 0, 0, 100, 50)
        Self.expect(Ellipse().inset(by: 5).path(in: Self.rect), 5, 5, 90, 40)
        #expect(Ellipse().path(in: Self.rect).contains(Point3D(x: 50, y: 25)))
        #expect(!Ellipse().path(in: Self.rect).contains(Point3D(x: 2, y: 2)))
    }

    @Test func capsule() {
        let path = Capsule().path(in: Self.rect)
        Self.expect(path, 0, 0, 100, 50)
        #expect(path == Path(roundedRect: Self.rect, cornerRadius: 25))
        #expect(!path.contains(Point3D(x: 1, y: 1)))
        #expect(path.contains(Point3D(x: 50, y: 1)))
        Self.expect(Capsule().inset(by: 5).path(in: Self.rect), 5, 5, 90, 40)
        let vertical = Capsule().path(in: Rect3D(x: 0, y: 0, width: 30, height: 90))
        #expect(vertical == Path(roundedRect: Rect3D(x: 0, y: 0, width: 30, height: 90), cornerRadius: 15))
        #expect(Capsule(style: .circular).style == .circular)
    }

    @Test func `insets keep their layout behavior`() {
        #expect(Rectangle().inset(by: 1).layoutDirectionBehavior == Rectangle().layoutDirectionBehavior)
        #expect(Capsule().inset(by: 1).layoutDirectionBehavior == Capsule().layoutDirectionBehavior)
    }
}
