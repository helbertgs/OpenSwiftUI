//
// OpenGLProgramSmokeTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@preconcurrency
import OpenGLAD
@testable import OpenSwiftUI
import Testing

/// Needs a display and a GPU driver. Set `OPENSWIFTUI_RUN_GL_TESTS=1` to run it.
@MainActor
@Suite("GLProgramSmoke", .enabled(if: OpenGLTestContext.isEnabled, "Set OPENSWIFTUI_RUN_GL_TESTS=1 to run the GL tests."))
struct OpenGLProgramSmokeTests {
    @Test func `every built in program compiles and links`() throws {
        let context = try OpenGLTestContext.make(width: 16, height: 16)
        _ = context
        let cache = ShaderCache()

        for descriptor in ShaderProgramDescriptor.all {
            do {
                let program = try cache.program(for: descriptor)
                #expect(program.identifier != 0, "\(descriptor.path)")
                for name in descriptor.reservedUniforms {
                    // A reserved uniform that the compiler optimized away reports -1, which is fine. Asking must not fail.
                    _ = program.uniformLocation(named: name)
                }
            } catch {
                Issue.record("\(descriptor.path): \(error)")
            }
        }
        #expect(cache.programCount == ShaderProgramDescriptor.all.count)
        cache.invalidate()
    }
}

/// Port of OpenCoreGraphics' `OpenGLSolidColorProgramTests`.
@MainActor
@Suite("GLSolidColorProgram", .enabled(if: OpenGLTestContext.isEnabled, "Set OPENSWIFTUI_RUN_GL_TESTS=1 to run the GL tests."))
struct OpenGLSolidColorProgramTests {
    @Test func `full viewport quad of system red reads back as SRGB red`() throws {
        let width = 8
        let height = 8
        let context = try OpenGLTestContext.make(width: width, height: height)
        _ = context
        let cache = ShaderCache()
        defer { cache.invalidate() }

        // A color attachment that stores sRGB-encoded values from linear shader output.
        var texture: GLuint = 0
        glad_glGenTextures(1, &texture)
        glad_glBindTexture(GLenum(GL_TEXTURE_2D), texture)
        glad_glTexImage2D(GLenum(GL_TEXTURE_2D), 0, GL_SRGB8_ALPHA8, GLsizei(width), GLsizei(height), 0, GLenum(GL_RGBA), GLenum(GL_UNSIGNED_BYTE), nil)
        var framebuffer: GLuint = 0
        glad_glGenFramebuffers(1, &framebuffer)
        glad_glBindFramebuffer(GLenum(GL_FRAMEBUFFER), framebuffer)
        glad_glFramebufferTexture2D(GLenum(GL_FRAMEBUFFER), GLenum(GL_COLOR_ATTACHMENT0), GLenum(GL_TEXTURE_2D), texture, 0)
        #expect(glad_glCheckFramebufferStatus(GLenum(GL_FRAMEBUFFER)) == GLenum(GL_FRAMEBUFFER_COMPLETE))
        glad_glViewport(0, 0, GLsizei(width), GLsizei(height))
        glad_glEnable(GLenum(GL_FRAMEBUFFER_SRGB))
        glad_glClearColor(0, 0, 0, 0)
        glad_glClear(GLbitfield(GL_COLOR_BUFFER_BIT))

        // The quad, in device pixels with a y-down projection.
        let w = Double(width), h = Double(height)
        let vertices: [GLfloat] = [0, 0, GLfloat(w), 0, 0, GLfloat(h), GLfloat(w), GLfloat(h)]
        var vertexArray: GLuint = 0
        var buffer: GLuint = 0
        glad_glGenVertexArrays(1, &vertexArray)
        glad_glBindVertexArray(vertexArray)
        glad_glGenBuffers(1, &buffer)
        glad_glBindBuffer(GLenum(GL_ARRAY_BUFFER), buffer)
        glad_glBufferData(
            GLenum(GL_ARRAY_BUFFER),
            GLsizeiptr(vertices.count * MemoryLayout<GLfloat>.size),
            vertices,
            GLenum(GL_STATIC_DRAW),
        )
        glad_glEnableVertexAttribArray(0)
        glad_glVertexAttribPointer(0, 2, GLenum(GL_FLOAT), GLboolean(GL_FALSE), GLsizei(2 * MemoryLayout<GLfloat>.size), nil)

        let red = Color.red.resolve(in: EnvironmentValues())
        var (descriptor, uniforms) = try ShaderUniforms.make(for: .color(red), bounds: Rect3D(x: 0, y: 0, width: w, height: h), transform: .identity)
        #expect(descriptor == .color)
        uniforms.set("uProjection", .mat4([
            2 / w, 0, 0, 0,
            0, -2 / h, 0, 0,
            0, 0, 1, 0,
            -1, 1, 0, 1,
        ]))
        let program = try cache.program(for: descriptor)
        program.apply(uniforms)
        glad_glDrawArrays(GLenum(GL_TRIANGLE_STRIP), 0, 4)

        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        glad_glReadPixels(0, 0, GLsizei(width), GLsizei(height), GLenum(GL_RGBA), GLenum(GL_UNSIGNED_BYTE), &pixels)
        glad_glDeleteBuffers(1, &buffer)
        glad_glDeleteVertexArrays(1, &vertexArray)
        glad_glDeleteFramebuffers(1, &framebuffer)
        glad_glDeleteTextures(1, &texture)

        let expected: [Int] = [255, 59, 48, 255]
        for pixel in 0 ..< (width * height) {
            for channel in 0 ..< 4 {
                let value = Int(pixels[pixel * 4 + channel])
                #expect(abs(value - expected[channel]) <= 1, "pixel \(pixel) channel \(channel) is \(value)")
            }
        }
    }
}
