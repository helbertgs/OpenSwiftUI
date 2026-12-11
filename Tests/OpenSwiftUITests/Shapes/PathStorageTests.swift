//
// PathStorageTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@Suite("PathStorage")
struct PathStorageTests {
    static func sample() -> Path {
        var path = Path()
        path.move(to: Point3D(x: 0, y: 0))
        path.addLine(to: Point3D(x: 10, y: 0))
        path.addQuadCurve(to: Point3D(x: 10, y: 10), control: Point3D(x: 12, y: 5))
        path.addCurve(to: Point3D(x: 0, y: 10), control1: Point3D(x: 8, y: 12), control2: Point3D(x: 2, y: 12))
        path.closeSubpath()
        return path
    }

    @Test func `for each returns elements in insertion order`() {
        var seen: [Path.Element] = []
        Self.sample().forEach { seen.append($0) }
        #expect(seen == [
            .move(to: Point3D(x: 0, y: 0)),
            .line(to: Point3D(x: 10, y: 0)),
            .quadCurve(to: Point3D(x: 10, y: 10), control: Point3D(x: 12, y: 5)),
            .curve(to: Point3D(x: 0, y: 10), control1: Point3D(x: 8, y: 12), control2: Point3D(x: 2, y: 12)),
            .closeSubpath,
        ])
    }

    @Test func `paths built the same way are equal`() {
        let a = Self.sample()
        let b = Self.sample()
        #expect(a == b)
        #expect(a.token != b.token)
        var c = Self.sample()
        c.addLine(to: Point3D(x: 1, y: 1))
        #expect(a != c)
    }

    @Test func `token is shared until mutation`() {
        let original = Self.sample()
        var copy = original
        #expect(copy.token == original.token)
        copy.addLine(to: Point3D(x: 50, y: 50))
        #expect(copy.token != original.token)
        let token = copy.token
        let untouched = copy
        #expect(untouched.token == token)
    }

    @Test func `empty path`() {
        let path = Path()
        #expect(path.isEmpty)
        #expect(path.currentPoint == nil)
        #expect(path.description.isEmpty)
        #expect(!Self.sample().isEmpty)
        #expect(Self.sample().description.hasSuffix("h"))
    }

    @Test func `appending is linear`() {
        var path = Path()
        path.move(to: .zero)
        for i in 1 ... 100_000 {
            path.addLine(to: Point3D(x: Double(i), y: Double(i % 7)))
        }
        #expect(path.elements.count == 100_001)
        #expect(path.boundingRect.size.width == 100_000)
    }
}
