//
// VectorArithmeticTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@Suite("VectorArithmetic")
struct VectorArithmeticTests {
    @Test func `double interpolates`() {
        #expect(10.0.interpolated(towards: 20, amount: 0.25) == 12.5)
        var value = 0.0
        value.interpolate(towards: 8, amount: 0.5)
        #expect(value == 4)
        #expect(3.0.magnitudeSquared == 9)
    }

    @Test func `point 3 D scales and interpolates`() {
        let a = Point3D(x: 0, y: 10, z: -4)
        let b = Point3D(x: 10, y: 20, z: 4)
        #expect(a.interpolated(towards: b, amount: 0.5) == Point3D(x: 5, y: 15, z: 0))
        #expect(b.scaled(by: 0.5) == Point3D(x: 5, y: 10, z: 2))
        #expect(Point3D(x: 1, y: 2, z: 2).magnitudeSquared == 9)
        var scaled = b
        scaled.scale(by: 2)
        #expect(scaled == Point3D(x: 20, y: 40, z: 8))
    }

    @Test func `size 3 D scales and interpolates`() {
        let a = Size3D(width: 10, height: 20, depth: 0)
        let b = Size3D(width: 30, height: 60, depth: 10)
        #expect(a.interpolated(towards: b, amount: 0.5) == Size3D(width: 20, height: 40, depth: 5))
        #expect(Size3D(width: 2, height: 3, depth: 6).magnitudeSquared == 49)
        let zeroed: Size3D = b.scaled(by: 0)
        #expect(zeroed.width == 0 && zeroed.height == 0 && zeroed.depth == 0)
    }

    @Test func `vector 3 D scales and interpolates`() {
        let a = Vector3D(x: 0, y: 0, z: 0)
        let b = Vector3D(x: 4, y: 8, z: 12)
        #expect(a.interpolated(towards: b, amount: 0.25) == Vector3D(x: 1, y: 2, z: 3))
        #expect(Vector3D(x: 1, y: 2, z: 2).magnitudeSquared == 9)
    }

    @Test func `rect 3 D is addable and interpolates`() {
        let a = Rect3D(origin: Point3D(x: 0, y: 0, z: 0), size: Size3D(width: 10, height: 10, depth: 0))
        let b = Rect3D(origin: Point3D(x: 100, y: 50, z: 0), size: Size3D(width: 30, height: 50, depth: 0))
        #expect(a + b - b == a)
        #expect(a.interpolated(towards: b, amount: 0.5) == Rect3D(origin: Point3D(x: 50, y: 25, z: 0), size: Size3D(width: 20, height: 30, depth: 0)))
        #expect(a.scaled(by: 2).size == Size3D(width: 20, height: 20, depth: 0))
    }

    @Test func `a curve animates an open spatial value`() {
        var context = AnimationContext<Point3D>()
        let half = Animation.linear(duration: 2).animate(value: Point3D(x: 10, y: 20, z: 0), time: 1, context: &context)
        #expect(half == Point3D(x: 5, y: 10, z: 0))
    }
}
