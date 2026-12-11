//
// OpenGLChecks.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
@preconcurrency import OpenGLAD
import OpenSpatial
@testable import OpenSwiftUI

/// Checks that need a real OpenGL context. Each returns the problems it found, so a test suite and a plain executable can both run them.
///
/// The opt-in suites call these under `OPENSWIFTUI_RUN_GL_TESTS=1`. This file does not import Testing, so a temporary executable
/// can run the same code where `swift test` cannot (see progress.md, "GL tests on macOS").
@MainActor
enum OpenGLChecks {
    /// Creates a 16×16 multisampled target, clears it to red, resizes it, resolves and reads red back.
    static func colorTarget() throws -> [String] {
        let context = try OpenGLTestContext.make(width: 32, height: 32)
        _ = context
        let device = Rendering.OpenGL.SystemDevice()
        device.resetState()
        var problems: [String] = []
        let target = try Rendering.OpenGL.ColorTarget(device: device, width: 16, height: 16, samples: 4)
        for side in [16, 24] {
            try target.resize(width: side, height: side)
            target.bind()
            device.clear(color: SIMD4(1, 0, 0, 1), stencil: 0)
            target.resolve(to: .texture)
            let bytes = target.readPixels()
            if bytes.count != side * side * 4 { problems.append("readback size \(bytes.count) for \(side)") }
            let center = ((side / 2) * side + side / 2) * 4
            if Array(bytes[center ..< center + 4]) != [255, 0, 0, 255] { problems.append("center at \(side) was \(Array(bytes[center ..< center + 4]))") }
        }
        if target.creationCount != 2 { problems.append("creationCount \(target.creationCount)") }
        return problems
    }

    /// A gray8 image next to a white one: the pixels have equal channels and match software.
    static func grayImage() throws -> [String] {
        let context = try OpenGLTestContext.make(width: 32, height: 32)
        _ = context
        let image = Image(graphicsImage: GraphicsImage(width: 2, height: 1, pixelFormat: .gray8, pixels: [255, 128]))
        let list = GraphicsContext.record(size: Size3D(width: 32, height: 32)) { c in
            c.fill(Path(Rect3D(x: 0, y: 0, width: 32, height: 32)), with: .color(Color(.sRGB, red: 0, green: 0, blue: 0)))
            c.draw(image.resizable().interpolation(.none), in: Rect3D(x: 0, y: 0, width: 32, height: 32))
        }
        let renderer = try Rendering.OpenGL.Renderer()
        try renderer.render(list, version: .init(value: 0), size: Size3D(width: 32, height: 32), scale: 1)
        let gl = renderer.readPixels()!
        let software = try Software.Renderer.render(list, size: Size3D(width: 32, height: 32))
        var problems: [String] = []
        for x in [8, 24] {
            let g = gl.pixel(x: x, y: 16)!, s = software.pixel(x: x, y: 16)!
            if !(g.red == g.green && g.green == g.blue) { problems.append("GL gray pixel \(g) has unequal channels") }
            if abs(Int(g.red) - Int(s.red)) > 3 { problems.append("GL \(g) differs from software \(s) at \(x)") }
        }
        let white = gl.pixel(x: 8, y: 16)!, gray = gl.pixel(x: 24, y: 16)!
        if white.red < 250 { problems.append("white was \(white)") }
        if !(gray.red > 100 && gray.red < 250) { problems.append("gray was \(gray)") }
        return problems
    }

    // MARK: Comparing the backends

    /// The outcome of one scene.
    struct SceneResult {
        var name: String
        /// Mean absolute difference per channel, in 1/255 steps.
        var meanDifference: Double
        var maximumDifference: Int
        var differingPixels: Int
        var tolerance: Int
        var report: PixelComparisonReport
        var gl: Pixel.Surface
        var software: Pixel.Surface

        /// A scene matches when the mean channel difference is within the tolerance (the measure of the OCG comparison suite).
        /// Anti-aliased edges differ by more than that on single pixels: GL uses 4 samples, software exact coverage.
        var passes: Bool { meanDifference <= Double(tolerance) }

        var summary: String {
            "\(name): mean \(String(format: "%.3f", meanDifference))/255, max \(maximumDifference), \(differingPixels) pixels over \(tolerance)/255 (limit \(tolerance) on the mean)"
        }
    }

    /// The GPU and driver, for the test output.
    static func gpuDescription() -> String {
        func string(_ name: Int32) -> String {
            glad_glGetString(GLenum(name)).map { String(cString: $0) } ?? "unknown"
        }
        return "\(string(GL_VENDOR)) / \(string(GL_RENDERER)) / OpenGL \(string(GL_VERSION))"
    }

    /// Renders `list` with both backends.
    static func renderBoth(_ list: DisplayList, size: Size3D, scale: Double = 1, with renderer: Rendering.OpenGL.Renderer) throws -> (gl: Pixel.Surface, software: Pixel.Surface) {
        try renderer.render(list, version: .init(value: 0), size: size, scale: scale)
        return try (renderer.readPixels()!, Software.Renderer.render(list, size: size, scale: scale))
    }

    /// Renders `scenes` with both backends in one hidden context.
    static func compare(_ scenes: [GoldenScene], samples: Int = 4) throws -> [SceneResult] {
        let context = try OpenGLTestContext.make(width: 64, height: 64)
        _ = context
        let renderer = try Rendering.OpenGL.Renderer(samples: samples)
        var results: [SceneResult] = []
        for scene in scenes {
            let (gl, software) = try renderBoth(scene.list, size: GoldenScenes.size, with: renderer)
            let tolerance = scene.curvedEdges ? 2 : 1
            let report = PixelComparison.compare(gl.bytes, software.bytes, width: gl.width, height: gl.height, tolerance: tolerance)
            var total = 0
            for i in 0 ..< gl.bytes.count { total += abs(Int(gl.bytes[i]) - Int(software.bytes[i])) }
            results.append(SceneResult(
                name: scene.name, meanDifference: Double(total) / Double(gl.bytes.count), maximumDifference: report.maxChannelDifference,
                differingPixels: report.differingPixelCount, tolerance: tolerance, report: report, gl: gl, software: software,
            ))
        }
        return results
    }

    /// Compares the named scenes. A scene that is not within its tolerance is listed with its `PixelComparisonReport`.
    static func scenes(_ names: [String]) throws -> [String] {
        let results = try compare(names.map { GoldenScenes.scene($0) })
        var problems: [String] = []
        for result in results {
            print("GL_COMPARISON \(result.summary)")
            if !result.passes { problems.append("\(result.summary). Report: \(result.report)") }
        }
        return problems
    }

    /// Every golden scene and every extra scene, in both backends, with the GPU and driver printed first.
    static func everyScene() throws -> [String] {
        let context = try OpenGLTestContext.make(width: 64, height: 64)
        print("GL_COMPARISON GPU: \(gpuDescription())")
        _ = context
        return try scenes((GoldenScenes.all + GoldenScenes.extras).map(\.name))
    }

    // MARK: Scenes with their own checks

    /// The red rectangle of US-057, at scale 1 and 2, is byte-identical in both backends.
    static func redRect() throws -> [String] {
        let context = try OpenGLTestContext.make(width: 32, height: 32)
        _ = context
        let renderer = try Rendering.OpenGL.Renderer()
        var problems: [String] = []
        for scale in [1.0, 2.0] {
            let size = Size3D(width: 4, height: 4)
            let list = GraphicsContext.record(size: size) { $0.fill(Path(Rect3D(x: 1, y: 1, width: 2, height: 2)), with: .color(.red)) }
            let (gl, software) = try renderBoth(list, size: size, scale: scale, with: renderer)
            let report = PixelComparison.compare(gl.bytes, software.bytes, width: gl.width, height: gl.height, tolerance: 0)
            if !report.isMatch { problems.append("scale \(scale): \(report)") }
        }
        return problems
    }

    /// The solid-color fixture shader fills a rectangle with `uArg0`.
    static func userShader() throws -> [String] {
        let context = try OpenGLTestContext.make(width: 32, height: 32)
        _ = context
        let renderer = try Rendering.OpenGL.Renderer()
        let library = ShaderLibrary(url: fixtureShaders)
        let size = Size3D(width: 16, height: 16)
        let list = GraphicsContext.record(size: size) {
            $0.fill(Path(Rect3D(x: 4, y: 4, width: 8, height: 8)), with: .shader(library.solid(.color(.red)), bounds: Rect3D(x: 4, y: 4, width: 8, height: 8)))
        }
        try renderer.render(list, version: .init(value: 0), size: size, scale: 1)
        let pixels = renderer.readPixels()!
        var problems: [String] = []
        if pixels.pixel(x: 8, y: 8) != Pixel(red: 255, green: 59, blue: 48, alpha: 255) { problems.append("center was \(String(describing: pixels.pixel(x: 8, y: 8)))") }
        if pixels.pixel(x: 1, y: 1) != Pixel(red: 0, green: 0, blue: 0, alpha: 0) { problems.append("outside was \(String(describing: pixels.pixel(x: 1, y: 1)))") }
        return problems
    }

    /// The `Shaders` folder of the test fixtures.
    static var fixtureShaders: URL {
        URL(fileURLWithPath: #filePath).resolvingSymlinksInPath()
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Resources/Shaders", isDirectory: true)
    }

    /// Translucent shapes over a transparent surface: alpha and straight color agree with software.
    static func partialAlpha() throws -> [String] {
        let context = try OpenGLTestContext.make(width: 32, height: 32)
        _ = context
        let renderer = try Rendering.OpenGL.Renderer()
        let (gl, software) = try renderBoth(GoldenScenes.partialAlpha(), size: GoldenScenes.size, with: renderer)
        func straight(_ p: Pixel) -> SIMD3<Double> {
            let a = Double(p.alpha) / 255
            return a > 0 ? SIMD3(Double(p.red), Double(p.green), Double(p.blue)) / a : .zero
        }
        var colorSum = 0.0, alphaSum = 0.0, visible = 0
        for y in 0 ..< gl.height {
            for x in 0 ..< gl.width {
                let g = gl.pixel(x: x, y: y)!, s = software.pixel(x: x, y: y)!
                alphaSum += Double(abs(Int(g.alpha) - Int(s.alpha)))
                guard g.alpha > 8, s.alpha > 8 else { continue }
                visible += 1
                let d = straight(g) - straight(s)
                colorSum += abs(d.x) + abs(d.y) + abs(d.z)
            }
        }
        var problems: [String] = []
        if visible == 0 { return ["no visible pixels"] }
        let color = colorSum / Double(visible * 3), alpha = alphaSum / Double(gl.width * gl.height)
        print("GL_COMPARISON partial-alpha color \(color)/255 alpha \(alpha)/255")
        if color > 4 { problems.append("straight color difference \(color)/255") }
        if alpha > 4 { problems.append("alpha difference \(alpha)/255") }
        return problems
    }

    /// An image and glyph pages are uploaded once, even when drawn twice.
    static func uploadsOnce() throws -> [String] {
        let context = try OpenGLTestContext.make(width: 32, height: 32)
        _ = context
        let renderer = try Rendering.OpenGL.Renderer()
        let list = GoldenScenes.textScene()
        try renderer.render(list, version: .init(value: 0), size: GoldenScenes.size, scale: 1)
        let first = renderer.textures.uploadCount
        try renderer.render(list, version: .init(value: 0), size: GoldenScenes.size, scale: 1)
        return renderer.textures.uploadCount == first ? [] : ["uploads went from \(first) to \(renderer.textures.uploadCount)"]
    }
}
