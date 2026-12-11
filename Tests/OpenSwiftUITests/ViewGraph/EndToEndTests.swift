//
// EndToEndTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import OpenSpatial
@testable import OpenSwiftUI
import Testing

/// The whole chain with the software backend: view, view graph, display list, pixels.
///
/// The sample's `MyApp` lives in the executable target and cannot be imported, so `SampleApp` below repeats it.
@MainActor @Suite("EndToEnd")
struct EndToEndTests {
    /// The sample's scene, with the tiny test font so that the pixels do not depend on a system font.
    private struct SampleApp: App {
        var body: some Scene {
            Window("OpenSwiftUI", id: "open-swiftui") {
                Text("Hello, World!").font(.custom("tiny-test", size: 17))
            }
            .defaultSize(Size3D(width: 900, height: 450))
        }
    }

    /// Registers `tiny-test.ttf` under the name `tiny-test`.
    private func registerTinyFont() throws {
        try FontLibrary.shared.register(FontFixtures.tinyFace(), as: "tiny-test")
    }

    private func helloWorld() throws -> ImageRenderer<some View> {
        try registerTinyFont()
        return ImageRenderer(content: Text("Hello, World!").font(.custom("tiny-test", size: 17)))
    }

    private func pixels(of renderer: ImageRenderer<some View>) throws -> GraphicsImage {
        let image = try #require(renderer.image)
        return try #require(image.resolve(in: EnvironmentValues())?.image)
    }

    // MARK: - Golden

    @Test func `hello world matches the golden`() throws {
        let image = try pixels(of: helloWorld())

        #expect(image.width > 0 && image.height > 0)
        try GoldenImages.assertMatchesGolden("hello-world", pixels: image.pixels, width: image.width, height: image.height)
    }

    /// The tiny font only draws `A`, so the golden of "Hello, World!" has the right size but no ink. This text has.
    @Test func `inked text matches the golden and is black on clear`() throws {
        try registerTinyFont()
        let image = try pixels(of: ImageRenderer(content: Text("AA AA").font(.custom("tiny-test", size: 17))))
        try GoldenImages.assertMatchesGolden("hello-world-ink", pixels: image.pixels, width: image.width, height: image.height)

        var inked = 0
        for index in stride(from: 0, to: image.pixels.count, by: 4) {
            let (red, green, blue, alpha) = (image.pixels[index], image.pixels[index + 1], image.pixels[index + 2], image.pixels[index + 3])
            // Premultiplied black is (0, 0, 0, a): black text with any coverage, clear where nothing is drawn.
            #expect(red == 0 && green == 0 && blue == 0)
            if alpha > 0 { inked += 1 }
        }
        #expect(inked > 0, "something is drawn")
        #expect(inked < image.width * image.height, "the background stays clear")
    }

    @Test func `the image has the size of the text`() throws {
        let renderer = try helloWorld()
        let image = try pixels(of: renderer)
        let size = measure(Text("Hello, World!").font(.custom("tiny-test", size: 17)), .unspecified)

        #expect(Double(image.width) == size.width.rounded(.up))
        #expect(Double(image.height) == size.height.rounded(.up))
    }

    // MARK: - The sample

    @Test func `the sample opens A 900 by 450 window with the text centered`() throws {
        try registerTinyFont()
        let sceneGraph = AppGraph(SampleApp())
        let rig = WindowManagerRig()
        let window = try #require(rig.manager.launch(sceneGraph.outputs.entries.wrappedValue).first)
        #expect(rig.system.titles[window.handle] == "OpenSwiftUI")
        let geometry = rig.system.geometry(of: window.handle)
        let windowSize = Size3D(width: Double(geometry.width), height: Double(geometry.height))
        #expect(windowSize == Size3D(width: 900, height: 450))

        let host = try #require(sceneGraph.firstHost())
        #expect(host.viewGraph.rootView is Attribute<Text>)
        host.viewGraph.setProposedSize(windowSize)
        host.viewGraph.updateOutputs(at: 0)
        let (list, _) = host.viewGraph.displayList()

        #expect(list.leaves.contains { if case .text = $0.value { true } else { false } })
        let size = host.viewGraph.sizeThatFits(Size3D(width: 900, height: 450))
        let frame = try #require(list.items.first).frame
        // The glyph run is recorded in the text's own space under a translation to the centered position.
        #expect(abs(frame.midX - 450) < 1, "centered horizontally")
        #expect(abs(frame.midY - 225) < 1, "centered vertically")
        #expect(abs(frame.size.width - size.width) < 1)
    }

    @Test func `resizing the window keeps the text centered`() throws {
        try registerTinyFont()
        let sceneGraph = AppGraph(SampleApp())
        let host = try #require(sceneGraph.firstHost())
        host.frame = Rect3D(x: 0, y: 0, width: 900, height: 450)
        host.viewGraph.updateOutputs(at: 0)
        let before = try #require(host.viewGraph.displayList().0.items.first).frame

        host.frame = Rect3D(x: 0, y: 0, width: 400, height: 300)
        host.viewGraph.updateOutputs(at: 0)
        let after = try #require(host.viewGraph.displayList().0.items.first).frame

        #expect(abs(before.midX - 450) < 1 && abs(before.midY - 225) < 1)
        #expect(abs(after.midX - 200) < 1 && abs(after.midY - 150) < 1)
        #expect(before.size == after.size)
    }

    @Test func `the sample with the default font draws black text`() throws {
        guard FontLocator.systemFont() != nil else {
            try Test.cancel("No system font on this machine.")
            return
        }
        let renderer = ImageRenderer(content: Text("Hello, World!"))
        let image = try pixels(of: renderer)

        #expect(image.width > 0 && image.height > 0)
        var inked = 0
        for index in stride(from: 0, to: image.pixels.count, by: 4) {
            #expect(image.pixels[index] == 0 && image.pixels[index + 1] == 0 && image.pixels[index + 2] == 0)
            if image.pixels[index + 3] > 0 { inked += 1 }
        }
        #expect(inked > 0, "the default system font draws glyphs")
    }
}
