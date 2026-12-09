//
// GLRenderer.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import OpenSpatial

/// How the 8 stencil bits are shared.
enum GLStencilBits {
    /// The first non-rectangular clip.
    static let firstClip = 0x80
    /// The second one.
    static let secondClip = 0x40
    /// The bits that count winding while a path is filled.
    static let winding = 0x3F
}

/// The area that later drawing may touch on the GPU.
///
/// `region` is a pixel rectangle, applied with `glScissor`. `stencilClips` are the clips that are not pixel-aligned rectangles:
/// they live in the stencil buffer, the first in bit `0x80` and the second in bit `0x40`. When more are nested, bit `0x40` keeps
/// the intersection of every clip from the second on, and is rebuilt by replaying the stack when one of them ends.
struct GLClip {

    /// A clip that is written into the stencil buffer.
    struct Stencil {
        var polylines: [PathFlattener.Polyline]
        var evenOdd: Bool
        var inverse: Bool
    }

    var region: Pixel.Region
    var stencilClips: [Stencil] = []

    /// The stencil bits that must be set for a pixel to be drawn.
    var mask: Int {
        switch stencilClips.count {
        case 0: 0
        case 1: GLStencilBits.firstClip
        default: GLStencilBits.firstClip | GLStencilBits.secondClip
        }
    }
}

/// Draws a display list on the GPU into an sRGB multisampled target.
///
/// The traversal is shared with the software backend (`TraversalState`, `DisplayListTraversal`). Paths are filled with
/// stencil-then-cover, groups and masks render into pooled framebuffers, and blend modes that fixed-function blending cannot
/// express use the `Internal/Blend` program.
@MainActor
final class GLRenderer : DisplayListRenderer {

    typealias State = TraversalState<GLClip>

    /// A framebuffer and the device rectangle it covers.
    @MainActor
    struct Frame {
        let target: GLColorTarget
        let originX: Int
        let originY: Int

        var region: Pixel.Region {
            Pixel.Region(minX: originX, minY: originY, maxX: originX + target.width, maxY: originY + target.height)
        }
    }

    let device: any GLDevice
    let shaders: ShaderCache
    let textures: GLTextureCache
    let batch: GLBatchBuffer
    let targets: GLTargetPool

    /// Samples per pixel of the root target and of the layers.
    let sampleCount: Int

    /// The target of the last `render`.
    var root: GLColorTarget?

    /// The pixel size of the last `render`.
    private(set) var pixelSize = (width: 0, height: 0)

    var atlases: [AtlasKey: Font.Atlas] = [:]
    var currentFrame: Frame?
    var projection: [Double] = []

    struct AtlasKey : Hashable {
        var face: Int
        var pixelSize: UInt64
    }

    /// Creates a renderer for the current OpenGL context.
    ///
    /// - Parameters:
    ///   - device: The GL calls. Tests pass a fake.
    ///   - programDriver: The shader compiler. Tests pass a fake.
    ///   - samples: The multisampling of the targets.
    init(device: any GLDevice = GLSystemDevice(), programDriver: any GLProgramDriver = GLSystemProgramDriver(), samples: Int = 4) throws(RenderingError) {
        self.device = device
        shaders = ShaderCache(driver: programDriver)
        textures = GLTextureCache(device: device)
        targets = GLTargetPool(device: device)
        sampleCount = samples
        do throws(GLBatchBuffer.Error) {
            batch = try GLBatchBuffer(device: device)
        } catch {
            throw .unsupported("the vertex buffer could not be created")
        }
    }

    // MARK: Rendering

    func render(_ list: DisplayList, version: DisplayList.Version, size: Size3D, scale: Double) throws(RenderingError) {
        let (width, height) = try DisplayListTraversal.pixelSize(of: size, scale: scale, maximumSide: device.maxTextureSize)
        try render(list, pixelWidth: width, pixelHeight: height, scale: scale)
    }

    /// Draws `list` into a target of exactly `pixelWidth × pixelHeight`, with `scale` device pixels per point.
    ///
    /// A window uses this overload: its framebuffer size is an integer the platform decided, and `ceil(points × scale)` could be one pixel off.
    func render(_ list: DisplayList, pixelWidth width: Int, pixelHeight height: Int, scale: Double) throws(RenderingError) {
        guard width > 0, height > 0, width <= device.maxTextureSize, height <= device.maxTextureSize, scale.isFinite, scale > 0 else {
            throw .invalidSize(Size3D(width: Double(width) / max(scale, 1e-9), height: Double(height) / max(scale, 1e-9)))
        }
        if let existing = root {
            try existing.resize(width: width, height: height)
        } else {
            root = try GLColorTarget(device: device, width: width, height: height, samples: sampleCount)
        }
        let target = root!
        pixelSize = (width, height)
        device.resetState()
        beginFrame(Frame(target: target, originX: 0, originY: 0))
        target.clear()
        let state = State(scale: scale, clip: GLClip(region: Pixel.Region(minX: 0, minY: 0, maxX: width, maxY: height)))
        do throws(RenderingError) {
            try draw(list, state)
        } catch {
            batch.discardPendingVertices()
            throw error
        }
        batch.flush()
        target.resolve(to: .texture)
    }

    /// The pixels of the last `render`, row 0 at the top, in the layout of the software backend.
    ///
    /// The GPU stores the sRGB encoding of premultiplied linear color. Software stores the encoding of the straight color times alpha,
    /// so translucent pixels are converted.
    func readPixels() -> Pixel.Surface? {
        guard let root, let surface = Pixel.Surface(width: pixelSize.width, height: pixelSize.height) else { return nil }
        let bytes = root.readPixels()
        let width = pixelSize.width, height = pixelSize.height
        var converted = surface
        for y in 0..<height {
            let source = (height - 1 - y) * width * 4
            for x in 0..<width {
                let o = source + x * 4
                let pixel = Pixel(red: bytes[o], green: bytes[o + 1], blue: bytes[o + 2], alpha: bytes[o + 3])
                if pixel.alpha == 255 || pixel.alpha == 0 {
                    converted.setPixel(pixel, x: x, y: y)
                } else {
                    let d = Software.Composition.decodeTable
                    let color = SIMD4(d[Int(pixel.red)], d[Int(pixel.green)], d[Int(pixel.blue)], Double(pixel.alpha) / 255)
                    converted.setPixel(Software.Composition.store(color, format: .rgba8Premultiplied), x: x, y: y)
                }
            }
        }
        return converted
    }

    /// Resizes the color target to the new framebuffer size and covers it with the viewport.
    ///
    /// Call it with the window's context current. A size of zero (a minimized window) is ignored. The next `render` draws at the new size.
    func resizeTarget(pixelWidth width: Int, pixelHeight height: Int) throws(RenderingError) {
        guard width > 0, height > 0 else { return }
        try root?.resize(width: width, height: height)
        if root != nil { pixelSize = (width, height) }
        device.setViewport(x: 0, y: 0, width: width, height: height)
    }

    /// Copies the last frame to the window framebuffer.
    func present() {
        root?.resolve(to: .window)
    }

    /// Deletes every GL object the renderer made. The renderer builds them again on the next `render`.
    func invalidate() {
        batch.discardPendingVertices()
        shaders.invalidate()
        textures.removeAll()
        targets.removeAll()
        atlases.removeAll()
        root = nil
        currentFrame = nil
    }

    // MARK: Frames

    var frame: Frame { currentFrame! }

    /// Makes `frame` current: binds it, covers it with the viewport, and builds its projection.
    func beginFrame(_ newFrame: Frame) {
        currentFrame = newFrame
        newFrame.target.bind()
        device.setSRGBEncoding(true)
        projection = GLRendererGeometry.orthographicProjection(
            width: Double(newFrame.target.width), height: Double(newFrame.target.height),
            originX: Double(newFrame.originX), originY: Double(newFrame.originY)
        )
    }

    /// A device rectangle in the frame's own `glScissor` coordinates (origin at the bottom left).
    func glRegion(_ region: Pixel.Region) -> Pixel.Region {
        let f = frame
        return Pixel.Region(
            minX: region.minX - f.originX, minY: f.originY + f.target.height - region.maxY,
            maxX: region.maxX - f.originX, maxY: f.originY + f.target.height - region.minY
        )
    }

    // MARK: Walking

    func draw(_ list: DisplayList, _ state: State) throws(RenderingError) {
        for item in list.items { try draw(item, state) }
    }

    func draw(_ item: DisplayList.Item, _ state: State) throws(RenderingError) {
        switch item.value {
        case .empty:
            break
        case .content(let content):
            try drawContent(content.value, frame: item.frame, state)
        case .effect(let effect, let sub):
            try drawEffect(effect, sub, state)
        }
    }

    func drawEffect(_ effect: DisplayList.Effect, _ sub: DisplayList, _ state: State) throws(RenderingError) {
        switch effect {
        case .identity, .transform, .blendMode:
            try draw(sub, state.pushing(effect))
        case .opacity:
            let pushed = state.pushing(effect)
            if sub.items.count <= 1 {
                try draw(sub, pushed)
            } else {
                // Several children must not show through each other: draw them as one layer.
                var inner = state
                inner.opacity = 1
                inner.blendMode = .normal
                try drawGroup(sub, state: inner, opacity: pushed.opacity, blendMode: state.blendMode)
            }
        case .clip(let path, let style, let options):
            try drawClipped(sub, path: path, evenOdd: style.isEOFilled, inverse: options.contains(.inverse), state)
        case .mask(let mask, let options):
            try drawMasked(sub, mask: mask, inverse: options.contains(.inverse), state)
        case .compositingGroup:
            var inner = state
            inner.opacity = 1
            inner.blendMode = .normal
            try drawGroup(sub, state: inner, opacity: state.opacity, blendMode: state.blendMode)
        case .filter(let filter):
            try drawFiltered(sub, filter: filter, state)
        }
    }

    // MARK: Content

    func drawContent(_ value: DisplayList.Content.Value, frame itemFrame: Rect3D, _ state: State) throws(RenderingError) {
        if GLBlendMode.mapping(for: state.blendMode) == .requiresBlendProgram {
            try drawBlended(value, frame: itemFrame, state)
            return
        }
        if state.opacity < 1, needsLayerForOpacity(value) {
            try drawLayered(opacity: state.opacity, state) { s throws(RenderingError) in
                try self.drawPlainContent(value, frame: itemFrame, s)
            }
            return
        }
        try drawPlainContent(value, frame: itemFrame, state)
    }

    /// Whether the content cannot carry opacity in its own program, and so is drawn into a layer first.
    private func needsLayerForOpacity(_ value: DisplayList.Content.Value) -> Bool {
        if case .shape(_, .shader, _) = value { return true }
        return false
    }

    /// Draws content with fixed-function blending only.
    func drawPlainContent(_ value: DisplayList.Content.Value, frame itemFrame: Rect3D, _ state: State) throws(RenderingError) {
        switch value {
        case .color(let color):
            guard !itemFrame.isNull else { return }
            try fill(Path(itemFrame), evenOdd: false, shading: .color(color), state)
        case .image(let image, let drawing):
            try drawImage(image, drawing, state)
        case .text(let text, let origin):
            try drawText(text, origin: origin, state)
        case .shape(let path, let shading, let style):
            switch style {
            case .fill(let fillStyle):
                try fill(path, evenOdd: fillStyle.isEOFilled, shading: shading, state)
            case .stroke(let stroke):
                let t = state.transform.components2D
                let scale = max(1e-6, max((t.a * t.a + t.b * t.b).squareRoot(), (t.c * t.c + t.d * t.d).squareRoot()))
                // The same user-space outline as software, so a non-uniform scale keeps its elliptical pen.
                let outline = Stroker.Cache.shared.outline(of: path, style: stroke, tolerance: Stroker.defaultTolerance / scale)
                try fill(outline, evenOdd: false, shading: shading, state)
            }
        }
    }

    // MARK: Submitting

    /// Draws vertices now, after making `program` current with `uniforms`.
    ///
    /// - Parameters:
    ///   - extraTextures: Textures for units above 0.
    ///   - flush: `false` leaves the vertices pending so the next call with the same state joins them (glyph quads).
    func submit(
        _ vertices: [Float],
        program: GLProgram,
        uniforms: ShaderUniforms?,
        texture: GLTexture? = nil,
        extraTextures: [(unit: Int, texture: GLTexture)] = [],
        blend: GLBlendState?,
        stencil: GLStencilState,
        scissor: Pixel.Region,
        colorWrite: Bool = true,
        flush: Bool = true
    ) {
        if let uniforms {
            batch.flush()
            var all = uniforms
            all.set("uProjection", .mat4(projection))
            program.apply(all)
        }
        device.setScissor(glRegion(scissor))
        device.setStencil(stencil)
        device.setColorWriteEnabled(colorWrite)
        for extra in extraTextures { extra.texture.bind(unit: extra.unit) }
        let state = GLBatchState(program: program.identifier, texture: texture?.identifier, blend: blend)
        do throws(GLBatchBuffer.Error) {
            try batch.append(vertices: vertices, state: state)
        } catch {
            assertionFailure("Vertex data is built in whole vertices.")
        }
        if flush { batch.flush() }
    }

    /// The stencil state that only tests the clip bits and writes nothing.
    func clipTest(_ clip: GLClip) -> GLStencilState {
        let mask = clip.mask
        guard mask != 0 else { return .disabled }
        var state = GLStencilState()
        state.isEnabled = true
        state.compare = .equal
        state.reference = mask
        state.compareMask = mask
        state.writeMask = 0
        return state
    }
}

/// Reuses framebuffers across frames. They are kept by size and sample count.
@MainActor
final class GLTargetPool {

    private struct Key : Hashable {
        var width: Int
        var height: Int
        var samples: Int
    }

    private let device: any GLDevice
    private var free: [Key: [GLColorTarget]] = [:]

    /// The most idle targets kept per size.
    let limitPerSize: Int

    /// How many targets were created, as opposed to reused.
    private(set) var createdCount = 0

    /// How many idle targets the pool holds.
    var idleCount: Int { free.values.reduce(0) { $0 + $1.count } }

    init(device: any GLDevice, limitPerSize: Int = 4) {
        self.device = device
        self.limitPerSize = limitPerSize
    }

    /// An idle target of exactly this size, or a new one.
    func acquire(width: Int, height: Int, samples: Int) throws(RenderingError) -> GLColorTarget {
        let key = Key(width: width, height: height, samples: samples)
        if var list = free[key], let target = list.popLast() {
            free[key] = list
            return target
        }
        createdCount += 1
        return try GLColorTarget(device: device, width: width, height: height, samples: samples)
    }

    /// Hands a target back. Targets over the limit are deleted.
    func release(_ target: GLColorTarget) {
        let key = Key(width: target.width, height: target.height, samples: target.samples)
        var list = free[key] ?? []
        if list.count < limitPerSize { list.append(target) }
        free[key] = list
    }

    func removeAll() {
        free.removeAll()
    }
}
