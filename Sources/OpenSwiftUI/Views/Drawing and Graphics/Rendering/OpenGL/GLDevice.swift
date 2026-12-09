//
// GLDevice.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@preconcurrency
import OpenGLAD

/// How a texture's bytes are laid out on the GPU.
enum GLTextureFormat : Equatable, Hashable, Sendable {
    /// `GL_SRGB8_ALPHA8`: four bytes, with the color channels sRGB-encoded.
    case srgba8
    /// `GL_R8`: one byte.
    case r8
}

/// How a texture's channels are read in a shader.
enum GLTextureSwizzle : Equatable, Hashable, Sendable {
    case identity
    /// `(r, r, r, 1)`
    case gray
    /// `(0, 0, 0, r)`
    case alpha
}

enum GLTextureFilter : Equatable, Hashable, Sendable {
    case nearest
    case linear
}

enum GLTextureWrap : Equatable, Hashable, Sendable {
    case clamp
    case `repeat`
}

/// The formats of a renderbuffer.
enum GLRenderbufferFormat : Equatable, Sendable {
    /// `GL_SRGB8_ALPHA8`
    case srgba8
    /// `GL_DEPTH24_STENCIL8`
    case depth24Stencil8
}

/// What a framebuffer's color attachment points at.
enum GLColorAttachment : Equatable, Sendable {
    case renderbuffer(Int)
    case texture(Int)
}

enum GLStencilCompare : Equatable, Sendable {
    case always, never, equal, notEqual, greater, less
}

enum GLStencilOperation : Equatable, Sendable {
    case keep, zero, replace, invert
    case incrementWrap, decrementWrap
}

/// The stencil operations of one face.
struct GLStencilOperations : Equatable, Sendable {
    var stencilFail: GLStencilOperation = .keep
    var depthFail: GLStencilOperation = .keep
    var pass: GLStencilOperation = .keep

    /// Only `pass` does something.
    init(pass: GLStencilOperation) { self.pass = pass }
    init() {}
}

/// The complete stencil state of a draw. Front and back faces differ only for the non-zero winding count.
struct GLStencilState : Equatable, Sendable {
    var isEnabled = false
    var compare: GLStencilCompare = .always
    var reference = 0
    var compareMask = 0xFF
    var writeMask = 0xFF
    var front = GLStencilOperations()
    var back = GLStencilOperations()

    static let disabled = GLStencilState()
}

/// The OpenGL calls the renderer makes, behind a seam so tests can run without a context. Every id is an `Int`.
///
/// Coordinates follow OpenGL: framebuffer rectangles have their origin at the bottom left.
@MainActor
protocol GLDevice {

    // MARK: Capabilities

    /// `GL_MAX_TEXTURE_SIZE`.
    var maxTextureSize: Int { get }
    /// `GL_MAX_SAMPLES`.
    var maxSamples: Int { get }
    /// Reads and clears the error flags. Returns the first error, or `0`.
    func takeError() -> Int

    // MARK: Vertex streaming

    /// A vertex array and a dynamic buffer set up for interleaved `x, y, u, v` floats, or `nil` when allocation fails.
    func createVertexStream() -> (vertexArray: Int, vertexBuffer: Int)?
    func upload(vertices: [Float], vertexArray: Int, vertexBuffer: Int)
    /// Sets the blend state, makes the program and texture current, and draws triangles.
    func draw(vertexCount: Int, state: GLBatchState)
    func deleteVertexStream(vertexArray: Int, vertexBuffer: Int)

    // MARK: Textures

    func createTexture() -> Int?
    func deleteTexture(_ texture: Int)
    func bind(texture: Int?, unit: Int)
    /// Allocates storage (`glTexImage2D`), with `bytes` when given.
    func allocate(texture: Int, width: Int, height: Int, format: GLTextureFormat, swizzle: GLTextureSwizzle, bytes: [UInt8]?)
    /// Replaces a rectangle (`glTexSubImage2D`).
    func update(texture: Int, x: Int, y: Int, width: Int, height: Int, format: GLTextureFormat, bytes: [UInt8])
    func setSampling(texture: Int, filter: GLTextureFilter, wrap: GLTextureWrap)

    // MARK: Framebuffers

    func createRenderbuffer(width: Int, height: Int, samples: Int, format: GLRenderbufferFormat) -> Int?
    func deleteRenderbuffer(_ renderbuffer: Int)
    func createFramebuffer() -> Int?
    func deleteFramebuffer(_ framebuffer: Int)
    func attach(framebuffer: Int, color: GLColorAttachment, depthStencil: Int?)
    /// `glCheckFramebufferStatus`. `36053` is `GL_FRAMEBUFFER_COMPLETE`.
    func status(of framebuffer: Int) -> Int
    /// Makes `framebuffer` the draw and read target. `0` is the window.
    func bind(framebuffer: Int)
    /// Copies a rectangle (`glBlitFramebuffer`). Rectangles are `(x, y, width, height)` from the bottom left.
    func blit(from source: Int, to destination: Int, sourceRect: Pixel.Region, destinationRect: Pixel.Region, includeStencil: Bool, linear: Bool)
    /// Reads RGBA8 bytes, bottom row first.
    func readPixels(framebuffer: Int, x: Int, y: Int, width: Int, height: Int) -> [UInt8]

    // MARK: State

    func setViewport(x: Int, y: Int, width: Int, height: Int)
    /// Clears color, and stencil to `stencil`, of the bound framebuffer. Scissor and masks are lifted for the clear.
    func clear(color: SIMD4<Double>, stencil: Int)
    /// A rectangle from the bottom left, or `nil` to switch the scissor test off.
    func setScissor(_ region: Pixel.Region?)
    /// A blend state, or `nil` to switch blending off.
    func setBlend(_ state: GLBlendState?)
    func setStencil(_ state: GLStencilState)
    func setColorWriteEnabled(_ enabled: Bool)
    /// `GL_FRAMEBUFFER_SRGB`.
    func setSRGBEncoding(_ enabled: Bool)
    /// `GL_MULTISAMPLE`: when off, every sample of a pixel is covered or not as one.
    func setMultisampling(_ enabled: Bool)
    /// Puts the global state in the renderer's baseline: no depth test, no culling, premultiplied alpha.
    func resetState()
}

/// The `GLDevice` that talks to the current context through glad.
@MainActor
struct GLSystemDevice : GLDevice {

    init() {}

    var maxTextureSize: Int {
        var value: GLint = 0
        glad_glGetIntegerv(GLenum(GL_MAX_TEXTURE_SIZE), &value)
        return Int(value)
    }

    var maxSamples: Int {
        var value: GLint = 0
        glad_glGetIntegerv(GLenum(GL_MAX_SAMPLES), &value)
        return Int(value)
    }

    func takeError() -> Int {
        var first = 0
        while true {
            let error = glad_glGetError()
            if error == GLenum(GL_NO_ERROR) { return first }
            if first == 0 { first = Int(error) }
        }
    }

    // MARK: Vertex streaming

    func createVertexStream() -> (vertexArray: Int, vertexBuffer: Int)? {
        var array: GLuint = 0
        var buffer: GLuint = 0
        glad_glGenVertexArrays(1, &array)
        glad_glGenBuffers(1, &buffer)
        guard array != 0, buffer != 0 else {
            if array != 0 { glad_glDeleteVertexArrays(1, &array) }
            if buffer != 0 { glad_glDeleteBuffers(1, &buffer) }
            return nil
        }
        glad_glBindVertexArray(array)
        glad_glBindBuffer(GLenum(GL_ARRAY_BUFFER), buffer)
        let stride = GLsizei(4 * MemoryLayout<Float>.stride)
        glad_glEnableVertexAttribArray(0)
        glad_glVertexAttribPointer(0, 2, GLenum(GL_FLOAT), GLboolean(GL_FALSE), stride, nil)
        glad_glEnableVertexAttribArray(1)
        glad_glVertexAttribPointer(1, 2, GLenum(GL_FLOAT), GLboolean(GL_FALSE), stride, UnsafeRawPointer(bitPattern: 2 * MemoryLayout<Float>.stride))
        return (Int(array), Int(buffer))
    }

    func upload(vertices: [Float], vertexArray: Int, vertexBuffer: Int) {
        glad_glBindVertexArray(GLuint(vertexArray))
        glad_glBindBuffer(GLenum(GL_ARRAY_BUFFER), GLuint(vertexBuffer))
        vertices.withUnsafeBytes { bytes in
            glad_glBufferData(GLenum(GL_ARRAY_BUFFER), GLsizeiptr(bytes.count), bytes.baseAddress, GLenum(GL_DYNAMIC_DRAW))
        }
    }

    func draw(vertexCount: Int, state: GLBatchState) {
        setBlend(state.blend)
        glad_glUseProgram(GLuint(state.program))
        bind(texture: state.texture, unit: 0)
        glad_glDrawArrays(GLenum(GL_TRIANGLES), 0, GLsizei(vertexCount))
    }

    func deleteVertexStream(vertexArray: Int, vertexBuffer: Int) {
        var array = GLuint(vertexArray)
        var buffer = GLuint(vertexBuffer)
        glad_glDeleteVertexArrays(1, &array)
        glad_glDeleteBuffers(1, &buffer)
    }

    // MARK: Textures

    func createTexture() -> Int? {
        var texture: GLuint = 0
        glad_glGenTextures(1, &texture)
        return texture == 0 ? nil : Int(texture)
    }

    func deleteTexture(_ texture: Int) {
        var texture = GLuint(texture)
        glad_glDeleteTextures(1, &texture)
    }

    func bind(texture: Int?, unit: Int) {
        glad_glActiveTexture(GLenum(GL_TEXTURE0) + GLenum(unit))
        glad_glBindTexture(GLenum(GL_TEXTURE_2D), GLuint(texture ?? 0))
    }

    func allocate(texture: Int, width: Int, height: Int, format: GLTextureFormat, swizzle: GLTextureSwizzle, bytes: [UInt8]?) {
        bind(texture: texture, unit: 0)
        glad_glPixelStorei(GLenum(GL_UNPACK_ALIGNMENT), 1)
        let (internalFormat, external) = Self.formats(format)
        let target = GLenum(GL_TEXTURE_2D)
        if let bytes {
            bytes.withUnsafeBytes { raw in
                glad_glTexImage2D(target, 0, internalFormat, GLsizei(width), GLsizei(height), 0, external, GLenum(GL_UNSIGNED_BYTE), raw.baseAddress)
            }
        } else {
            glad_glTexImage2D(target, 0, internalFormat, GLsizei(width), GLsizei(height), 0, external, GLenum(GL_UNSIGNED_BYTE), nil)
        }
        var mask: [GLint]
        switch swizzle {
        case .identity: mask = [GL_RED, GL_GREEN, GL_BLUE, GL_ALPHA]
        case .gray: mask = [GL_RED, GL_RED, GL_RED, GL_ONE]
        case .alpha: mask = [GL_ZERO, GL_ZERO, GL_ZERO, GL_RED]
        }
        glad_glTexParameteriv(target, GLenum(GL_TEXTURE_SWIZZLE_RGBA), &mask)
    }

    func update(texture: Int, x: Int, y: Int, width: Int, height: Int, format: GLTextureFormat, bytes: [UInt8]) {
        bind(texture: texture, unit: 0)
        glad_glPixelStorei(GLenum(GL_UNPACK_ALIGNMENT), 1)
        let (_, external) = Self.formats(format)
        bytes.withUnsafeBytes { raw in
            glad_glTexSubImage2D(GLenum(GL_TEXTURE_2D), 0, GLint(x), GLint(y), GLsizei(width), GLsizei(height), external, GLenum(GL_UNSIGNED_BYTE), raw.baseAddress)
        }
    }

    func setSampling(texture: Int, filter: GLTextureFilter, wrap: GLTextureWrap) {
        bind(texture: texture, unit: 0)
        let target = GLenum(GL_TEXTURE_2D)
        let f = filter == .nearest ? GL_NEAREST : GL_LINEAR
        let w = wrap == .clamp ? GL_CLAMP_TO_EDGE : GL_REPEAT
        glad_glTexParameteri(target, GLenum(GL_TEXTURE_MIN_FILTER), f)
        glad_glTexParameteri(target, GLenum(GL_TEXTURE_MAG_FILTER), f)
        glad_glTexParameteri(target, GLenum(GL_TEXTURE_WRAP_S), w)
        glad_glTexParameteri(target, GLenum(GL_TEXTURE_WRAP_T), w)
    }

    private static func formats(_ format: GLTextureFormat) -> (internal: GLint, external: GLenum) {
        switch format {
        case .srgba8: (GL_SRGB8_ALPHA8, GLenum(GL_RGBA))
        case .r8: (GL_R8, GLenum(GL_RED))
        }
    }

    // MARK: Framebuffers

    func createRenderbuffer(width: Int, height: Int, samples: Int, format: GLRenderbufferFormat) -> Int? {
        var renderbuffer: GLuint = 0
        glad_glGenRenderbuffers(1, &renderbuffer)
        guard renderbuffer != 0 else { return nil }
        glad_glBindRenderbuffer(GLenum(GL_RENDERBUFFER), renderbuffer)
        let internalFormat = GLenum(format == .srgba8 ? GL_SRGB8_ALPHA8 : GL_DEPTH24_STENCIL8)
        if samples > 0 {
            glad_glRenderbufferStorageMultisample(GLenum(GL_RENDERBUFFER), GLsizei(samples), internalFormat, GLsizei(width), GLsizei(height))
        } else {
            glad_glRenderbufferStorage(GLenum(GL_RENDERBUFFER), internalFormat, GLsizei(width), GLsizei(height))
        }
        return Int(renderbuffer)
    }

    func deleteRenderbuffer(_ renderbuffer: Int) {
        var renderbuffer = GLuint(renderbuffer)
        glad_glDeleteRenderbuffers(1, &renderbuffer)
    }

    func createFramebuffer() -> Int? {
        var framebuffer: GLuint = 0
        glad_glGenFramebuffers(1, &framebuffer)
        return framebuffer == 0 ? nil : Int(framebuffer)
    }

    func deleteFramebuffer(_ framebuffer: Int) {
        var framebuffer = GLuint(framebuffer)
        glad_glDeleteFramebuffers(1, &framebuffer)
    }

    func attach(framebuffer: Int, color: GLColorAttachment, depthStencil: Int?) {
        glad_glBindFramebuffer(GLenum(GL_FRAMEBUFFER), GLuint(framebuffer))
        switch color {
        case .renderbuffer(let id):
            glad_glFramebufferRenderbuffer(GLenum(GL_FRAMEBUFFER), GLenum(GL_COLOR_ATTACHMENT0), GLenum(GL_RENDERBUFFER), GLuint(id))
        case .texture(let id):
            glad_glFramebufferTexture2D(GLenum(GL_FRAMEBUFFER), GLenum(GL_COLOR_ATTACHMENT0), GLenum(GL_TEXTURE_2D), GLuint(id), 0)
        }
        if let depthStencil {
            glad_glFramebufferRenderbuffer(GLenum(GL_FRAMEBUFFER), GLenum(GL_DEPTH_STENCIL_ATTACHMENT), GLenum(GL_RENDERBUFFER), GLuint(depthStencil))
        }
    }

    func status(of framebuffer: Int) -> Int {
        glad_glBindFramebuffer(GLenum(GL_FRAMEBUFFER), GLuint(framebuffer))
        return Int(glad_glCheckFramebufferStatus(GLenum(GL_FRAMEBUFFER)))
    }

    func bind(framebuffer: Int) {
        glad_glBindFramebuffer(GLenum(GL_FRAMEBUFFER), GLuint(framebuffer))
    }

    func blit(from source: Int, to destination: Int, sourceRect: Pixel.Region, destinationRect: Pixel.Region, includeStencil: Bool, linear: Bool) {
        glad_glBindFramebuffer(GLenum(GL_READ_FRAMEBUFFER), GLuint(source))
        glad_glBindFramebuffer(GLenum(GL_DRAW_FRAMEBUFFER), GLuint(destination))
        glad_glDisable(GLenum(GL_SCISSOR_TEST))
        let mask = GLbitfield(GL_COLOR_BUFFER_BIT) | (includeStencil ? GLbitfield(GL_STENCIL_BUFFER_BIT) : 0)
        glad_glBlitFramebuffer(
            GLint(sourceRect.minX), GLint(sourceRect.minY), GLint(sourceRect.maxX), GLint(sourceRect.maxY),
            GLint(destinationRect.minX), GLint(destinationRect.minY), GLint(destinationRect.maxX), GLint(destinationRect.maxY),
            mask, GLenum(linear ? GL_LINEAR : GL_NEAREST)
        )
        glad_glBindFramebuffer(GLenum(GL_FRAMEBUFFER), GLuint(destination))
    }

    func readPixels(framebuffer: Int, x: Int, y: Int, width: Int, height: Int) -> [UInt8] {
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        glad_glBindFramebuffer(GLenum(GL_READ_FRAMEBUFFER), GLuint(framebuffer))
        glad_glPixelStorei(GLenum(GL_PACK_ALIGNMENT), 1)
        glad_glReadPixels(GLint(x), GLint(y), GLsizei(width), GLsizei(height), GLenum(GL_RGBA), GLenum(GL_UNSIGNED_BYTE), &bytes)
        return bytes
    }

    // MARK: State

    func setViewport(x: Int, y: Int, width: Int, height: Int) {
        glad_glViewport(GLint(x), GLint(y), GLsizei(width), GLsizei(height))
    }

    func clear(color: SIMD4<Double>, stencil: Int) {
        glad_glDisable(GLenum(GL_SCISSOR_TEST))
        glad_glColorMask(GLboolean(GL_TRUE), GLboolean(GL_TRUE), GLboolean(GL_TRUE), GLboolean(GL_TRUE))
        glad_glStencilMask(0xFF)
        glad_glClearColor(GLfloat(color.x), GLfloat(color.y), GLfloat(color.z), GLfloat(color.w))
        glad_glClearStencil(GLint(stencil))
        glad_glClear(GLbitfield(GL_COLOR_BUFFER_BIT) | GLbitfield(GL_STENCIL_BUFFER_BIT))
    }

    func setScissor(_ region: Pixel.Region?) {
        guard let region else {
            glad_glDisable(GLenum(GL_SCISSOR_TEST))
            return
        }
        glad_glEnable(GLenum(GL_SCISSOR_TEST))
        glad_glScissor(GLint(region.minX), GLint(region.minY), GLsizei(region.width), GLsizei(region.height))
    }

    func setBlend(_ state: GLBlendState?) {
        guard let state else {
            glad_glDisable(GLenum(GL_BLEND))
            return
        }
        glad_glEnable(GLenum(GL_BLEND))
        glad_glBlendEquation(GLenum(GL_FUNC_ADD))
        glad_glBlendFuncSeparate(Self.value(state.sourceRGB), Self.value(state.destinationRGB), Self.value(state.sourceAlpha), Self.value(state.destinationAlpha))
    }

    func setStencil(_ state: GLStencilState) {
        guard state.isEnabled else {
            glad_glDisable(GLenum(GL_STENCIL_TEST))
            return
        }
        glad_glEnable(GLenum(GL_STENCIL_TEST))
        glad_glStencilFunc(Self.value(state.compare), GLint(state.reference), GLuint(state.compareMask))
        glad_glStencilMask(GLuint(state.writeMask))
        glad_glStencilOpSeparate(GLenum(GL_FRONT), Self.value(state.front.stencilFail), Self.value(state.front.depthFail), Self.value(state.front.pass))
        glad_glStencilOpSeparate(GLenum(GL_BACK), Self.value(state.back.stencilFail), Self.value(state.back.depthFail), Self.value(state.back.pass))
    }

    func setColorWriteEnabled(_ enabled: Bool) {
        let flag = GLboolean(enabled ? GL_TRUE : GL_FALSE)
        glad_glColorMask(flag, flag, flag, flag)
    }

    func setSRGBEncoding(_ enabled: Bool) {
        if enabled { glad_glEnable(GLenum(GL_FRAMEBUFFER_SRGB)) } else { glad_glDisable(GLenum(GL_FRAMEBUFFER_SRGB)) }
    }

    func setMultisampling(_ enabled: Bool) {
        if enabled { glad_glEnable(GLenum(GL_MULTISAMPLE)) } else { glad_glDisable(GLenum(GL_MULTISAMPLE)) }
    }

    func resetState() {
        glad_glDisable(GLenum(GL_DEPTH_TEST))
        glad_glDisable(GLenum(GL_CULL_FACE))
        glad_glDisable(GLenum(GL_DITHER))
        glad_glEnable(GLenum(GL_MULTISAMPLE))
        glad_glEnable(GLenum(GL_FRAMEBUFFER_SRGB))
        glad_glPixelStorei(GLenum(GL_UNPACK_ALIGNMENT), 1)
    }

    // MARK: Constants

    private static func value(_ factor: GLBlendFactor) -> GLenum {
        switch factor {
        case .zero: GLenum(GL_ZERO)
        case .one: GLenum(GL_ONE)
        case .sourceColor: GLenum(GL_SRC_COLOR)
        case .oneMinusSourceColor: GLenum(GL_ONE_MINUS_SRC_COLOR)
        case .sourceAlpha: GLenum(GL_SRC_ALPHA)
        case .oneMinusSourceAlpha: GLenum(GL_ONE_MINUS_SRC_ALPHA)
        case .destinationColor: GLenum(GL_DST_COLOR)
        case .destinationAlpha: GLenum(GL_DST_ALPHA)
        case .oneMinusDestinationAlpha: GLenum(GL_ONE_MINUS_DST_ALPHA)
        }
    }

    private static func value(_ compare: GLStencilCompare) -> GLenum {
        switch compare {
        case .always: GLenum(GL_ALWAYS)
        case .never: GLenum(GL_NEVER)
        case .equal: GLenum(GL_EQUAL)
        case .notEqual: GLenum(GL_NOTEQUAL)
        case .greater: GLenum(GL_GREATER)
        case .less: GLenum(GL_LESS)
        }
    }

    private static func value(_ operation: GLStencilOperation) -> GLenum {
        switch operation {
        case .keep: GLenum(GL_KEEP)
        case .zero: GLenum(GL_ZERO)
        case .replace: GLenum(GL_REPLACE)
        case .invert: GLenum(GL_INVERT)
        case .incrementWrap: GLenum(GL_INCR_WRAP)
        case .decrementWrap: GLenum(GL_DECR_WRAP)
        }
    }
}
