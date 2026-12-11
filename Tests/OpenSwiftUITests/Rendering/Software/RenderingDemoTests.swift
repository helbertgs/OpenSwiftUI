//
// RenderingDemoTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI
import Testing

/// The scene of the sample's rendering demo (`OPENSWIFTUI_SAMPLE=rendering-demo`), rendered in software.
///
/// The text uses the system font, so the golden exists per platform (`Golden/<platform>/rendering-demo.rgba`). A platform without
/// a golden skips the comparison.
@MainActor
@Suite("RenderingDemo")
struct RenderingDemoTests {
    @Test func `the sample records what the tests record`() throws {
        // The lists are not equal as values (the image has a fresh identity each time), so compare what they draw.
        let sample = GraphicsContext.record(size: RenderingDemoScene.size, RenderingDemoScene.draw(into:))
        let fromTests = RenderingDemoScene.displayList()
        #expect(fromTests.items.isEmpty == false)
        #expect(sample.items.count == fromTests.items.count)
        let a = try Software.Renderer.render(sample, size: RenderingDemoScene.size)
        let b = try Software.Renderer.render(fromTests, size: RenderingDemoScene.size)
        #expect(a.bytes == b.bytes)
    }

    @Test func `software renders the scene`() throws {
        let surface = try Software.Renderer.render(RenderingDemoScene.displayList(), size: RenderingDemoScene.size)
        #expect(surface.width == 360 && surface.height == 240)
        // The gradient card, the circle stroke, the clipped image and the text each leave their color in the picture.
        #expect(surface.pixel(x: 40, y: 40) != surface.pixel(x: 5, y: 5))
        #expect(surface.pixel(x: 290, y: 22) != surface.pixel(x: 5, y: 5))
        #expect(surface.pixel(x: 60, y: 176) != surface.pixel(x: 5, y: 5))
        #expect(surface.pixel(x: 22, y: 138) == surface.pixel(x: 5, y: 5))
    }

    @Test func `software matches the rendering demo golden`() throws {
        let surface = try Software.Renderer.render(RenderingDemoScene.displayList(), size: RenderingDemoScene.size)
        try GoldenImages.assertMatchesGolden("rendering-demo", pixels: surface.bytes, width: surface.width, height: surface.height, tolerance: 1)
    }
}
