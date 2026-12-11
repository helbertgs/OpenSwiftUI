//
// PathTransformTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@Suite("PathTransform")
struct PathTransformTests {
    static let rect = Rect3D(x: 10, y: 20, width: 30, height: 40)

    @Test(arguments: [
        AffineTransform3D.scale(x: 2, y: 3),
        AffineTransform3D.translation(x: 5, y: -7),
        AffineTransform3D.scale(x: 0.5, y: 2).concatenating(.translation(x: 1, y: 1)),
    ])
    func `bounds match the transformed rect`(_ transform: AffineTransform3D) {
        let bounds = Path(Self.rect).applying(transform).boundingRect
        let expected = transform.apply(to: Self.rect)
        #expect(abs(bounds.minX - expected.minX) < 1e-9 && abs(bounds.minY - expected.minY) < 1e-9)
        #expect(abs(bounds.size.width - expected.size.width) < 1e-9)
        #expect(abs(bounds.size.height - expected.size.height) < 1e-9)
    }

    @Test func `identity returns an equal path`() {
        let path = Path(ellipseIn: Self.rect)
        #expect(path.applying(.identity) == path)
    }

    @Test func `offset is A translation`() {
        let moved = Path(Self.rect).offsetBy(dx: 3, dy: 4)
        #expect(moved.boundingRect == Rect3D(x: 13, y: 24, width: 30, height: 40))
        #expect(moved.currentPoint == Path(Self.rect).currentPoint.map { Point3D(x: $0.x + 3, y: $0.y + 4) })
    }

    @Test func `curves stay curves`() {
        var kinds: [String] = []
        Path(ellipseIn: Self.rect).applying(.rotation(Angle2D(degrees: 30))).forEach {
            if case .curve = $0 { kinds.append("c") }
        }
        #expect(kinds.count == 4)
    }
}
