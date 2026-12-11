//
// OpenGLRendererTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import OpenSpatial
@testable import OpenSwiftUI
import Testing

/// A renderer wired to fakes, so what it asks of OpenGL can be read back.
@MainActor
struct FakeGLRenderer {
    let device = FakeGLDevice()
    let programs = FakeGLProgramDriver()
    let renderer: Rendering.OpenGL.Renderer

    init(samples: Int = 4, maxTextureSize: Int = 4096) throws {
        device.maxTextureSize = maxTextureSize
        renderer = try Rendering.OpenGL.Renderer(device: device, programDriver: programs, samples: samples)
    }

    func render(_ list: DisplayList, size: Double = 128, scale: Double = 1) throws {
        try renderer.render(list, version: .init(value: 0), size: Size3D(width: size, height: size), scale: scale)
    }

    func render(size: Double = 128, _ body: (inout GraphicsContext) -> Void) throws {
        try render(GraphicsContext.record(size: Size3D(width: size, height: size), body), size: size)
    }

    /// The stencil states of the calls, in order.
    var stencils: [Rendering.OpenGL.StencilState] { device.stencilStates }
}

/// The GL backend: what it asks of the driver (no GPU needed), and, with `OPENSWIFTUI_RUN_GL_TESTS=1`, how it compares with software.
@MainActor
@Suite("Rendering.OpenGL.Renderer")
struct OpenGLRendererTests {
    // MARK: Skeleton (US-105)

    @Test func `renders into an SRGB target and resolves it`() throws {
        let fake = try FakeGLRenderer()
        try fake.render(GoldenScenes.record { $0.fill(Path(Rect3D(x: 1, y: 1, width: 2, height: 2)), with: .color(.red)) }, size: 4)
        #expect(fake.device.calls.contains(.createRenderbuffer(width: 4, height: 4, samples: 4, format: .srgba8)))
        #expect(fake.device.calls.contains(.srgb(true)))
        #expect(fake.device.calls.contains { if case .blit = $0 { true } else { false } })
        #expect(fake.renderer.pixelSize == (4, 4))
    }

    @Test func `color content is one quad with the color program`() throws {
        let fake = try FakeGLRenderer()
        let list = DisplayList(items: [DisplayList.Item(frame: Rect3D(x: 1, y: 1, width: 2, height: 2), value: .content(.init(.color(Color.red.resolve(in: EnvironmentValues())))))])
        try fake.render(list, size: 4)
        // A fan of two triangles into the stencil, then the cover quad.
        #expect(fake.device.drawCalls.map(\.vertexCount) == [6, 6])
        let colorSource = try ShaderSource.load(.color)
        #expect(fake.programs.compiled.contains { $0.source == colorSource.fragment })
    }

    @Test func `read pixels flips rows so row zero is the top`() throws {
        let fake = try FakeGLRenderer()
        // Two rows of one pixel: the bottom GL row (first) is red, the top row is blue.
        fake.device.pixelsToRead = [255, 0, 0, 255, 0, 0, 255, 255]
        try fake.renderer.render(DisplayList(), version: .init(value: 0), size: Size3D(width: 1, height: 2), scale: 1)
        let surface = try #require(fake.renderer.readPixels())
        #expect(surface.pixel(x: 0, y: 0) == Pixel(red: 0, green: 0, blue: 255, alpha: 255))
        #expect(surface.pixel(x: 0, y: 1) == Pixel(red: 255, green: 0, blue: 0, alpha: 255))
    }

    @Test func `translucent readback uses the software layout`() throws {
        let fake = try FakeGLRenderer()
        // GL stores encode(premultiplied linear): half-transparent white is encode(0.5) = 188 in every color channel.
        fake.device.pixelsToRead = [188, 188, 188, 128]
        try fake.renderer.render(DisplayList(), version: .init(value: 0), size: Size3D(width: 1, height: 1), scale: 1)
        let pixel = try #require(fake.renderer.readPixels()?.pixel(x: 0, y: 0))
        // Software stores encode(straight white) * alpha = 255 * 128/255 = 128.
        #expect(pixel.alpha == 128 && abs(Int(pixel.red) - 128) <= 1)
    }

    @Test func `invalid sizes throw before any object is made`() throws {
        let fake = try FakeGLRenderer()
        #expect(throws: RenderingError.self) {
            try fake.renderer.render(DisplayList(), version: .init(value: 0), size: Size3D(width: 0, height: 4), scale: 1)
        }
        #expect(!fake.device.calls.contains { if case .createFramebuffer = $0 { true } else { false } })
    }

    @Test func `a size above the texture limit throws`() throws {
        let fake = try FakeGLRenderer(maxTextureSize: 64)
        #expect(throws: RenderingError.surfaceTooLarge(width: 128, height: 128)) { try fake.render(DisplayList(), size: 128) }
    }

    // MARK: Fills (US-106)

    @Test func `non zero fill counts winding with increment and decrement wrap`() throws {
        let fake = try FakeGLRenderer()
        try fake.render { $0.fill(Path(ellipseIn: Rect3D(x: 10, y: 10, width: 40, height: 40)), with: .color(.red)) }
        let count = try #require(fake.stencils.first { $0.writeMask == 0x3F && $0.front.pass == .incrementWrap })
        #expect(count.back.pass == .decrementWrap)
        #expect(count.compare == .equal && count.compareMask == 0)
        #expect(fake.device.calls.contains(.colorWrite(false)))
    }

    @Test func `even odd fill inverts the winding bits`() throws {
        let fake = try FakeGLRenderer()
        try fake.render { $0.fill(Path(ellipseIn: Rect3D(x: 10, y: 10, width: 40, height: 40)), with: .color(.red), style: FillStyle(eoFill: true)) }
        let count = try #require(fake.stencils.first { $0.writeMask == 0x3F && $0.front.pass == .invert })
        #expect(count.back.pass == .invert)
        #expect(!fake.stencils.contains { $0.front.pass == .incrementWrap })
    }

    @Test func `cover quad paints where the stencil is not zero and clears it`() throws {
        let fake = try FakeGLRenderer()
        try fake.render { $0.fill(Path(Rect3D(x: 10, y: 10, width: 40, height: 40)), with: .color(.red)) }
        let cover = try #require(fake.stencils.last { $0.writeMask == 0x3F && $0.front.pass == .zero })
        #expect(cover.compare == .less && cover.reference == 0 && cover.compareMask == 0x3F)
        #expect(cover.back.pass == .zero)
        // The cover quad is the last draw, and it blends as premultiplied source-over.
        #expect(fake.device.drawCalls.last?.state.blend == .normal)
    }

    @Test func `a fill outside the clip draws nothing`() throws {
        let fake = try FakeGLRenderer()
        try fake.render { c in
            c.clip(to: Path(Rect3D(x: 0, y: 0, width: 10, height: 10)))
            c.fill(Path(Rect3D(x: 50, y: 50, width: 10, height: 10)), with: .color(.red))
        }
        #expect(fake.device.drawCalls.isEmpty)
    }

    // MARK: Strokes (US-107)

    @Test func `stroke fills the outline non zero`() throws {
        let fake = try FakeGLRenderer()
        try fake.render { $0.stroke(Path(ellipseIn: Rect3D(x: 10, y: 10, width: 40, height: 40)), with: .color(.red), style: StrokeStyle(lineWidth: 4)) }
        #expect(fake.stencils.contains { $0.front.pass == .incrementWrap })
        #expect(!fake.stencils.contains { $0.front.pass == .invert })
    }

    // MARK: Clips (US-108)

    @Test func `aligned rect clip uses the scissor only`() throws {
        let fake = try FakeGLRenderer()
        try fake.render { c in
            c.clip(to: Path(Rect3D(x: 16, y: 32, width: 20, height: 10)))
            c.fill(Path(Rect3D(x: 0, y: 0, width: 128, height: 128)), with: .color(.red))
        }
        // Device y 32..<42 of a 128-high target is GL rows 86..<96.
        #expect(fake.device.calls.contains(.scissor(Pixel.Region(minX: 16, minY: 86, maxX: 36, maxY: 96))))
        #expect(!fake.stencils.contains { $0.writeMask == 0xFF || $0.writeMask == 0x80 })
    }

    @Test func `nested rect clips intersect the scissor`() throws {
        let fake = try FakeGLRenderer()
        try fake.render { c in
            c.clip(to: Path(Rect3D(x: 0, y: 0, width: 50, height: 50)))
            c.clip(to: Path(Rect3D(x: 30, y: 30, width: 50, height: 50)))
            c.fill(Path(Rect3D(x: 0, y: 0, width: 128, height: 128)), with: .color(.red))
        }
        #expect(fake.device.calls.contains(.scissor(Pixel.Region(minX: 30, minY: 78, maxX: 50, maxY: 98))))
    }

    @Test func `a round clip is written into bit 0 x 80 then tested`() throws {
        let fake = try FakeGLRenderer()
        try fake.render { c in
            c.clip(to: Path(ellipseIn: Rect3D(x: 10, y: 10, width: 60, height: 60)))
            c.fill(Path(Rect3D(x: 0, y: 0, width: 128, height: 128)), with: .color(.red))
        }
        #expect(fake.stencils.contains { $0.front.pass == .replace && $0.reference & 0x80 != 0 })
        // Drawing under the clip only passes where bit 0x80 is set, and counts winding on the other bits.
        #expect(fake.stencils.contains { $0.compare == .equal && $0.reference == 0x80 && $0.compareMask == 0x80 && $0.writeMask == 0x3F })
        // When the clip ends its bit is cleared.
        #expect(fake.stencils.last { $0.writeMask == 0x80 }?.front.pass == .zero)
    }

    @Test func `a second round clip uses bit 0 x 40`() throws {
        let fake = try FakeGLRenderer()
        try fake.render { c in
            c.clip(to: Path(ellipseIn: Rect3D(x: 10, y: 10, width: 80, height: 80)))
            c.clip(to: Path(ellipseIn: Rect3D(x: 20, y: 20, width: 80, height: 80)))
            c.fill(Path(Rect3D(x: 0, y: 0, width: 128, height: 128)), with: .color(.red))
        }
        #expect(fake.stencils.contains { $0.front.pass == .replace && $0.reference == 0xC0 })
        #expect(fake.stencils.contains { $0.compare == .equal && $0.compareMask == 0xC0 && $0.reference == 0xC0 && $0.writeMask == 0x3F })
    }

    @Test func `a fourth level narrows bit 0 x 40 and replays the stack on pop`() throws {
        let fake = try FakeGLRenderer()
        try fake.render(GoldenScenes.nestedClips())
        // From the third clip on, bit 0x40 is narrowed: cleared where the new clip does not hold.
        #expect(fake.stencils.contains { $0.writeMask == 0x40 && $0.front.pass == .zero && $0.compare == .equal && $0.reference == 0xC0 })
        // The inverse clip narrows with its own test.
        #expect(fake.stencils.contains { $0.writeMask == 0x40 && $0.front.pass == .zero && $0.compare == .less })
        // A narrowed bit is restored by replaying the clips below, so bit 0x40 is rewritten after being cleared.
        let writes = fake.stencils.enumerated().filter { $0.element.writeMask == 0x40 || $0.element.reference & 0x40 != 0 && $0.element.front.pass == .replace }
        #expect(writes.count >= 4)
    }

    @Test func `inverse clips are written outside the path`() throws {
        let fake = try FakeGLRenderer()
        try fake.render { c in
            c.clip(to: Path(Rect3D(x: 10, y: 10, width: 60, height: 60)), options: .inverse)
            c.fill(Path(Rect3D(x: 0, y: 0, width: 128, height: 128)), with: .color(.red))
        }
        // Even a pixel-aligned rectangle goes through the stencil when it is inverted; outside means winding zero.
        #expect(fake.stencils.contains { $0.front.pass == .replace && $0.compare == .equal && $0.compareMask == 0x3F })
    }

    // MARK: Gradients and user shaders (US-109, US-110)

    @Test func `each gradient kind uses its own program`() throws {
        let fake = try FakeGLRenderer()
        let g = Gradient(colors: [.red, .blue])
        try fake.render { c in
            c.fill(Path(Rect3D(x: 0, y: 0, width: 20, height: 20)), with: .linearGradient(g, startPoint: .zero, endPoint: Point3D(x: 20, y: 0)))
            c.fill(Path(Rect3D(x: 20, y: 0, width: 20, height: 20)), with: .radialGradient(g, center: Point3D(x: 30, y: 10), startRadius: 0, endRadius: 10))
            c.fill(Path(Rect3D(x: 40, y: 0, width: 20, height: 20)), with: .conicGradient(g, center: Point3D(x: 50, y: 10)))
        }
        for descriptor in [ShaderProgramDescriptor.linearGradient, .radialGradient, .angularGradient] {
            let source = try ShaderSource.load(descriptor)
            #expect(fake.programs.compiled.contains { $0.source == source.fragment }, "\(descriptor.name)")
        }
    }

    @Test func `a gradient with no length draws nothing`() throws {
        let fake = try FakeGLRenderer()
        let g = Gradient(colors: [.red, .blue])
        try fake.render { $0.fill(Path(Rect3D(x: 0, y: 0, width: 20, height: 20)), with: .linearGradient(g, startPoint: .zero, endPoint: .zero)) }
        #expect(fake.device.drawCalls.isEmpty)
    }

    @Test func `a user shader gets its program from the cache once`() throws {
        let fake = try FakeGLRenderer()
        let library = ShaderLibrary(url: OpenGLChecks.fixtureShaders)
        let shading = GraphicsContext.Shading.shader(library.solid(.color(.red)), bounds: Rect3D(x: 0, y: 0, width: 8, height: 8))
        try fake.render { c in
            c.fill(Path(Rect3D(x: 0, y: 0, width: 8, height: 8)), with: shading)
            c.fill(Path(Rect3D(x: 10, y: 0, width: 8, height: 8)), with: shading)
        }
        let source = try library.solid.resolveSources()
        #expect(fake.programs.compiled.filter { $0.source == source.fragment }.count == 1)
        let names = fake.programs.uniformLookups
        #expect(names.contains("uBounds") && names.contains("uArg0") && names.contains("uProjection"))
    }

    @Test func `a shader fill with opacity renders through A layer`() throws {
        let fake = try FakeGLRenderer()
        let library = ShaderLibrary(url: OpenGLChecks.fixtureShaders)
        try fake.render { c in
            c.opacity = 0.5
            c.fill(Path(Rect3D(x: 0, y: 0, width: 8, height: 8)), with: .shader(library.solid(.color(.red)), bounds: .zero))
        }
        #expect(fake.renderer.targets.createdCount == 1)
    }

    @Test func `the software backend does not render shaders`() {
        let library = ShaderLibrary(url: OpenGLChecks.fixtureShaders)
        let list = GraphicsContext.record(size: Size3D(width: 8, height: 8)) {
            $0.fill(Path(Rect3D(x: 0, y: 0, width: 8, height: 8)), with: .shader(library.solid(.color(.red)), bounds: .zero))
        }
        #expect(throws: RenderingError.unsupported("shader")) { _ = try Software.Renderer.render(list, size: Size3D(width: 8, height: 8)) }
    }

    // MARK: Images and glyphs (US-111, US-112)

    @Test func `the same image is uploaded once across draws and frames`() throws {
        let fake = try FakeGLRenderer()
        let list = GoldenScenes.images()
        try fake.render(list)
        let first = fake.renderer.textures.uploadCount
        #expect(first >= 2) // the color image and the gray one
        try fake.render(list)
        #expect(fake.renderer.textures.uploadCount == first)
    }

    @Test func `interpolation none samples nearest and other modes linear`() throws {
        let fake = try FakeGLRenderer()
        let picture = Image(graphicsImage: GoldenScenes.testImage())
        try fake.render { c in
            c.draw(picture.resizable().interpolation(.none), in: Rect3D(x: 0, y: 0, width: 16, height: 16))
        }
        #expect(fake.device.calls.contains { if case .setSampling(_, .nearest, .clamp) = $0 { true } else { false } })
        let linear = try FakeGLRenderer()
        try linear.render { c in c.draw(picture.resizable().interpolation(.high), in: Rect3D(x: 0, y: 0, width: 16, height: 16)) }
        #expect(linear.device.calls.contains { if case .setSampling(_, .linear, .clamp) = $0 { true } else { false } })
    }

    @Test func `tiled images repeat`() throws {
        let fake = try FakeGLRenderer()
        let picture = Image(graphicsImage: GoldenScenes.testImage())
        try fake.render { c in c.draw(picture.resizable(resizingMode: .tile).interpolation(.none), in: Rect3D(x: 0, y: 0, width: 32, height: 32)) }
        #expect(fake.device.calls.contains { if case .setSampling(_, .nearest, .repeat) = $0 { true } else { false } })
        let paint = try FakeGLRenderer()
        try paint.render { c in c.fill(Path(Rect3D(x: 0, y: 0, width: 32, height: 32)), with: .style(ImagePaint(image: picture))) }
        #expect(paint.device.calls.contains { if case .setSampling(_, .nearest, .repeat) = $0 { true } else { false } })
    }

    @Test func `nine slice draws nine quads`() throws {
        let fake = try FakeGLRenderer()
        let picture = Image(graphicsImage: GoldenScenes.testImage())
        try fake.render { c in
            c.draw(picture.resizable(capInsets: EdgeInsets(top: 2, leading: 2, bottom: 2, trailing: 2)), in: Rect3D(x: 0, y: 0, width: 40, height: 40))
        }
        #expect(fake.device.drawCalls.last?.vertexCount == 9 * 6)
    }

    @Test func `the same text drawn twice uploads each atlas page once`() throws {
        let fake = try FakeGLRenderer()
        let list = GoldenScenes.textScene()
        try fake.render(list)
        let pageAllocations = fake.device.calls.filter { if case .allocate(_, 1024, 1024, .r8, _, true) = $0 { true } else { false } }
        #expect(!pageAllocations.isEmpty)
        let uploads = fake.renderer.textures.uploadCount
        try fake.render(list)
        #expect(fake.renderer.textures.uploadCount == uploads)
        #expect(!fake.device.calls.contains { if case .update(_, _, _, 1024, 1024, .r8) = $0 { true } else { false } })
    }

    @Test func `glyph quads of A page are batched`() throws {
        let fake = try FakeGLRenderer()
        try fake.render { c in c.draw(GoldenScenes.text("AIA AI IAA"), in: Rect3D(x: 0, y: 0, width: 120, height: 20)) }
        // One line, one page, one color: all its glyphs are one draw.
        let textDraws = fake.device.drawCalls.filter { $0.state.texture != nil }
        #expect(textDraws.count == 1)
        #expect(textDraws[0].vertexCount % 6 == 0 && textDraws[0].vertexCount >= 6 * 8)
    }

    // MARK: Groups, blends and effects (US-113, US-114, US-115)

    @Test func `group layers are reused across frames`() throws {
        let fake = try FakeGLRenderer()
        let list = GoldenScenes.groupsOpacity()
        try fake.render(list)
        let created = fake.renderer.targets.createdCount
        #expect(created >= 1)
        try fake.render(list)
        try fake.render(list)
        #expect(fake.renderer.targets.createdCount == created)
        #expect(fake.renderer.targets.idleCount == created)
    }

    @Test func `a layer above the texture limit throws`() throws {
        let fake = try FakeGLRenderer(maxTextureSize: 64)
        try fake.render(DisplayList(), size: 64)
        let state = Rendering.OpenGL.Renderer.State(scale: 1, clip: Rendering.OpenGL.Clip(region: Pixel.Region(minX: 0, minY: 0, maxX: 64, maxY: 64)))
        #expect(throws: RenderingError.surfaceTooLarge(width: 100, height: 20)) {
            _ = try fake.renderer.renderLayer(area: Pixel.Region(minX: 0, minY: 0, maxX: 100, maxY: 20), state: state) { _ throws(RenderingError) in }
        }
    }

    @Test func `a mask renders two layers and composites them`() throws {
        let fake = try FakeGLRenderer()
        try fake.render(GoldenScenes.groupsMask())
        let composite = try ShaderSource.load(.composite)
        #expect(fake.programs.compiled.contains { $0.source == composite.fragment })
        #expect(fake.renderer.targets.createdCount == 2)
    }

    @Test func `fixed function blend modes never need the blend program`() throws {
        let fake = try FakeGLRenderer()
        try fake.render { c in
            c.blendMode = .plusLighter
            c.fill(Path(Rect3D(x: 0, y: 0, width: 20, height: 20)), with: .color(.red))
        }
        let blend = try ShaderSource.load(.blend)
        #expect(!fake.programs.compiled.contains { $0.source == blend.fragment })
        #expect(fake.device.drawCalls.last?.state.blend == Rendering.OpenGL.BlendState(sourceRGB: .one, destinationRGB: .one, sourceAlpha: .one, destinationAlpha: .one))
    }

    @Test(arguments: [GraphicsContext.BlendMode.difference, .hue, .multiply, .overlay])
    func `advanced blend modes use the blend program for every content type`(mode: GraphicsContext.BlendMode) throws {
        guard Rendering.OpenGL.BlendMode.mapping(for: mode) == .requiresBlendProgram else { return }
        let picture = Image(graphicsImage: GoldenScenes.testImage())
        let blend = try ShaderSource.load(.blend)
        for content in 0 ..< 3 {
            let fake = try FakeGLRenderer()
            try fake.render { c in
                c.blendMode = mode
                switch content {
                case 0: c.fill(Path(Rect3D(x: 0, y: 0, width: 20, height: 20)), with: .color(.red))
                case 1: c.draw(picture.resizable(), in: Rect3D(x: 0, y: 0, width: 20, height: 20))
                default: c.draw(GoldenScenes.text("AIA"), in: Rect3D(x: 0, y: 0, width: 40, height: 20))
                }
            }
            #expect(fake.programs.compiled.contains { $0.source == blend.fragment }, "content \(content)")
            // The destination is copied into the target's texture first.
            #expect(fake.device.calls.contains { if case let .blit(_, to, _, _) = $0, to != 0 { true } else { false } })
            let uploaded = fake.programs.uploaded.contains { if case .int(mode.rawValue) = $0.value { true } else { false } }
            #expect(uploaded, "uMode must carry the raw value \(mode.rawValue)")
        }
    }

    @Test func `blur and shadow render through two blur passes`() throws {
        let fake = try FakeGLRenderer()
        try fake.render(GoldenScenes.effects())
        let blur = try ShaderSource.load(.blur)
        #expect(fake.programs.compiled.contains { $0.source == blur.fragment })
        // The blur rule is the software rule: sigma is half the radius, in device pixels.
        #expect(Rendering.OpenGL.ShadowRenderer.sigma(radius: 6, transform: .scale(x: 2, y: 2)) == 6)
        #expect(Rendering.OpenGL.ShadowRenderer.kernelRadius(sigma: 2) == 6)
        #expect(Rendering.OpenGL.ShadowRenderer.offset(x: 4, y: -3, transform: .scale(x: 2, y: 2)) == (8, -6))
        #expect(fake.programs.uploaded.contains { if case .ivec2(1, 0) = $0.value { true } else { false } })
        #expect(fake.programs.uploaded.contains { if case .ivec2(0, 1) = $0.value { true } else { false } })
    }

    @Test func `unsupported filters and shadow options throw`() throws {
        let fake = try FakeGLRenderer()
        let list = DisplayList(items: [GoldenScenes.effect(.filter(.shadow(color: .black, radius: 2, x: 0, y: 0, options: .invertsAlpha)), [GoldenScenes.rect(0, 0, 8, 8)])])
        #expect(throws: RenderingError.self) { try fake.render(list) }
    }

    // MARK: Lifecycle

    @Test func `invalidate deletes programs and forgets the target`() throws {
        let fake = try FakeGLRenderer()
        try fake.render { $0.fill(Path(Rect3D(x: 0, y: 0, width: 8, height: 8)), with: .color(.red)) }
        fake.renderer.invalidate()
        #expect(!fake.programs.deletedPrograms.isEmpty)
        #expect(fake.renderer.root == nil)
        try fake.render { $0.fill(Path(Rect3D(x: 0, y: 0, width: 8, height: 8)), with: .color(.red)) }
        #expect(fake.renderer.root != nil)
    }

    // MARK: Real GPU (opt-in)

    @Test(.enabled(if: OpenGLTestContext.isEnabled))
    func `the red rectangle is byte identical to software`() throws {
        let problems = try OpenGLChecks.redRect()
        #expect(problems.isEmpty, "\(problems)")
    }

    @Test(.enabled(if: OpenGLTestContext.isEnabled))
    func `fill shapes match software`() throws {
        let problems = try OpenGLChecks.scenes(["fill-shapes"])
        #expect(problems.isEmpty, "\(problems)")
    }

    @Test(.enabled(if: OpenGLTestContext.isEnabled))
    func `strokes match software`() throws {
        let problems = try OpenGLChecks.scenes(["shapes", "strokes"])
        #expect(problems.isEmpty, "\(problems)")
    }

    @Test(.enabled(if: OpenGLTestContext.isEnabled))
    func `clips match software`() throws {
        let problems = try OpenGLChecks.scenes(["clips", "nested-clips"])
        #expect(problems.isEmpty, "\(problems)")
    }

    @Test(.enabled(if: OpenGLTestContext.isEnabled))
    func `gradients match software`() throws {
        let problems = try OpenGLChecks.scenes(["gradients", "gradients-more"])
        #expect(problems.isEmpty, "\(problems)")
    }

    @Test(.enabled(if: OpenGLTestContext.isEnabled))
    func `groups and masks match software`() throws {
        let problems = try OpenGLChecks.scenes(["groups-opacity", "groups-mask"])
        #expect(problems.isEmpty, "\(problems)")
    }

    @Test(.enabled(if: OpenGLTestContext.isEnabled))
    func `images match software`() throws {
        let problems = try OpenGLChecks.scenes(["images", "image-paint"])
        #expect(problems.isEmpty, "\(problems)")
    }

    @Test(.enabled(if: OpenGLTestContext.isEnabled))
    func `effects match software`() throws {
        let problems = try OpenGLChecks.scenes(["effects"])
        #expect(problems.isEmpty, "\(problems)")
    }
}

@MainActor
@Suite("GLUserShader")
struct OpenGLUserShaderTests {
    @Test func `the fixture shader outputs its argument`() throws {
        let source = try ShaderLibrary(url: OpenGLChecks.fixtureShaders).solid.resolveSources()
        #expect(source.fragment.contains("FragColor = uArg0"))
        #expect(try source.vertex == (ShaderSource.load(.color)).vertex)
    }

    @Test(.enabled(if: OpenGLTestContext.isEnabled))
    func `a rectangle is filled with the shader color`() throws {
        let problems = try OpenGLChecks.userShader()
        #expect(problems.isEmpty, "\(problems)")
    }
}

@MainActor
@Suite("GLPartialAlphaComparison")
struct OpenGLPartialAlphaComparisonTests {
    @Test func `the scene is translucent on A transparent surface`() throws {
        let surface = try Software.Renderer.render(GoldenScenes.partialAlpha(), size: GoldenScenes.size)
        let inside = try #require(surface.pixel(x: 20, y: 20))
        #expect(inside.alpha > 100 && inside.alpha < 150)
        #expect(surface.pixel(x: 1, y: 1)?.alpha == 0)
    }

    @Test(.enabled(if: OpenGLTestContext.isEnabled))
    func `partial alpha matches software`() throws {
        let problems = try OpenGLChecks.partialAlpha()
        #expect(problems.isEmpty, "\(problems)")
    }
}

@MainActor
@Suite("GLGlyphComparison")
struct OpenGLGlyphComparisonTests {
    @Test(.enabled(if: OpenGLTestContext.isEnabled))
    func `the text scene matches software`() throws {
        let problems = try OpenGLChecks.scenes(["text"])
        #expect(problems.isEmpty, "\(problems)")
    }

    @Test(.enabled(if: OpenGLTestContext.isEnabled))
    func `drawing the same text again uploads nothing`() throws {
        let problems = try OpenGLChecks.uploadsOnce()
        #expect(problems.isEmpty, "\(problems)")
    }
}

@MainActor
@Suite("GLBlendModeComparison")
struct OpenGLBlendModeComparisonTests {
    @Test(.enabled(if: OpenGLTestContext.isEnabled))
    func `the blend scene and the image and text row match software`() throws {
        let problems = try OpenGLChecks.scenes(["blend", "blend-image-text"])
        #expect(problems.isEmpty, "\(problems)")
    }
}
