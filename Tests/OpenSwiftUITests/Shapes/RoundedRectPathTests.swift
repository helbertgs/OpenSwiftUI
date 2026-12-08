//
// RoundedRectPathTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
import Testing
@testable import OpenSwiftUI

@Suite("RoundedRectPath")
struct RoundedRectPathTests {
    static let rect = Rect3D(x: 10, y: 20, width: 100, height: 60)

    static func hasPoint(_ path: Path, _ x: Double, _ y: Double) -> Bool {
        path.points.contains { abs($0.x - x) < 1e-9 && abs($0.y - y) < 1e-9 }
    }

    @Test func boundsEqualTheRect() {
        let path = Path(roundedRect: Self.rect, cornerRadius: 12)
        let bounds = path.boundingRect
        #expect(abs(bounds.minX - 10) < 1e-9 && abs(bounds.minY - 20) < 1e-9)
        #expect(abs(bounds.size.width - 100) < 1e-9 && abs(bounds.size.height - 60) < 1e-9)
    }

    @Test func containsTheCenterButNotTheExactCorner() {
        let path = Path(roundedRect: Self.rect, cornerRadius: 12)
        #expect(path.contains(Self.rect.center))
        #expect(!path.contains(Point3D(x: 10.5, y: 20.5)))
        #expect(!path.contains(Point3D(x: 110, y: 80)))
        #expect(path.contains(Point3D(x: 60, y: 21)))
    }

    @Test func oversizedRadiusEqualsACapsule() {
        let huge = Path(roundedRect: Self.rect, cornerRadius: 1000)
        let capsule = Path(roundedRect: Self.rect, cornerRadius: 30)
        #expect(huge == capsule)
        #expect(Self.hasPoint(huge, 40, 20) && Self.hasPoint(huge, 80, 20))
    }

    @Test func cornerSizeIsClampedPerAxis() {
        let path = Path(roundedRect: Self.rect, cornerSize: Size3D(width: 500, height: 5))
        #expect(!path.isEmpty)
        #expect(Self.hasPoint(path, 10 + 50, 20))
        #expect(Self.hasPoint(path, 10, 25))
    }

    @Test func zeroRadiusIsASharpRectangle() {
        let path = Path(roundedRect: Self.rect, cornerRadius: 0)
        #expect(path.elements == Path(Self.rect).elements)
    }

    @Test func styleParameterIsAccepted() {
        #expect(Path(roundedRect: Self.rect, cornerRadius: 8, style: .circular) == Path(roundedRect: Self.rect, cornerRadius: 8, style: .continuous))
    }

    // MARK: Per-corner radii

    @Test func onlyTopLeadingRoundedKeepsTheOtherCornersSharp() {
        let radii = RectangleCornerRadii(topLeading: 20, topTrailing: 0, bottomLeading: 0, bottomTrailing: 0)
        let path = Path(roundedRect: Self.rect, cornerRadii: radii)
        #expect(Self.hasPoint(path, 110, 20)) // top trailing
        #expect(Self.hasPoint(path, 110, 80)) // bottom trailing
        #expect(Self.hasPoint(path, 10, 80)) // bottom leading
        #expect(!Self.hasPoint(path, 10, 20)) // top leading is rounded away
        #expect(Self.hasPoint(path, 30, 20) && Self.hasPoint(path, 10, 40))
        var curves = 0
        path.forEach { if case .curve = $0 { curves += 1 } }
        #expect(curves == 1)
    }

    @Test func overlappingRadiiScaleDownProportionally() {
        let radii = RectangleCornerRadii(topLeading: 80, topTrailing: 80, bottomLeading: 0, bottomTrailing: 0)
        let path = Path(roundedRect: Self.rect, cornerRadii: radii)
        // Both radii exceed half of the 100 pt top side, so each is scaled to 50.
        #expect(Self.hasPoint(path, 60, 20))
        #expect(abs(path.boundingRect.size.width - 100) < 1e-9)
    }

    @Test func uniformRadiiMatchTheUniformConstructor() {
        let r = RectangleCornerRadii(topLeading: 9, topTrailing: 9, bottomLeading: 9, bottomTrailing: 9)
        #expect(Path(roundedRect: Self.rect, cornerRadii: r) == Path(roundedRect: Self.rect, cornerRadius: 9))
    }

    @Test func transformIsApplied() {
        var path = Path()
        path.addRoundedRect(in: Self.rect, cornerRadius: 10, transform: .translation(x: 100, y: 0))
        #expect(abs(path.boundingRect.minX - 110) < 1e-9)
    }
}
