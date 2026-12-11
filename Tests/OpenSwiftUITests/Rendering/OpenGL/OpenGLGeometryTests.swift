//
// OpenGLGeometryTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@Suite("GLGeometry")
struct OpenGLGeometryTests {
    @Test func `projection is column major Y down`() {
        let m = Rendering.OpenGL.RendererGeometry.orthographicProjection(width: 200, height: 100)
        #expect(m == [2 / 200, 0, 0, 0, 0, -2 / 100, 0, 0, 0, 0, -1, 0, -1, 1, 0, 1])
    }

    @Test(arguments: [(64.0, 64.0), (200.0, 100.0), (1.0, 7.0)])
    func `origin and far corner map to NDC`(width: Double, height: Double) {
        let m = Rendering.OpenGL.RendererGeometry.orthographicProjection(width: width, height: height)
        let origin = Rendering.OpenGL.RendererGeometry.project(Point3D(x: 0, y: 0), with: m)
        let corner = Rendering.OpenGL.RendererGeometry.project(Point3D(x: width, y: height), with: m)
        let middle = Rendering.OpenGL.RendererGeometry.project(Point3D(x: width / 2, y: height / 2), with: m)
        #expect(abs(origin.x + 1) < 1e-12 && abs(origin.y - 1) < 1e-12) // y-down: was (-1, -1) in OCG
        #expect(abs(corner.x - 1) < 1e-12 && abs(corner.y + 1) < 1e-12)
        #expect(abs(middle.x) < 1e-12 && abs(middle.y) < 1e-12)
    }

    @Test func `projection of A partial target starts at its origin`() {
        let m = Rendering.OpenGL.RendererGeometry.orthographicProjection(width: 20, height: 10, originX: 30, originY: 40)
        let a = Rendering.OpenGL.RendererGeometry.project(Point3D(x: 30, y: 40), with: m)
        let b = Rendering.OpenGL.RendererGeometry.project(Point3D(x: 50, y: 50), with: m)
        #expect(abs(a.x + 1) < 1e-12 && abs(a.y - 1) < 1e-12)
        #expect(abs(b.x - 1) < 1e-12 && abs(b.y + 1) < 1e-12)
    }

    @Test func `quad has two triangles with UVs`() {
        let q = Rendering.OpenGL.RendererGeometry.quad(Rect3D(x: 1, y: 2, width: 3, height: 4))
        #expect(q.count == 24)
        #expect(Array(q[0 ..< 4]) == [1, 2, 0, 0])
        #expect(Array(q[16 ..< 20]) == [4, 6, 1, 1])
    }

    @Test func `triangle fan covers each polyline from its first point`() {
        let square = PathFlattener.Polyline(points: [Point3D(x: 0, y: 0), Point3D(x: 4, y: 0), Point3D(x: 4, y: 4), Point3D(x: 0, y: 4)], isClosed: true)
        let line = PathFlattener.Polyline(points: [Point3D(x: 0, y: 0), Point3D(x: 1, y: 1)], isClosed: false)
        let fan = Rendering.OpenGL.RendererGeometry.triangleFan([square, line])
        #expect(fan.count == 2 * 3 * 4)
        #expect(Array(fan[0 ..< 4]) == [0, 0, 0, 0])
        #expect(Array(fan[4 ..< 8]) == [4, 0, 0, 0])
        #expect(Rendering.OpenGL.RendererGeometry.bounds(of: [square])?.maxX == 4)
        #expect(Rendering.OpenGL.RendererGeometry.bounds(of: []) == nil)
    }
}
