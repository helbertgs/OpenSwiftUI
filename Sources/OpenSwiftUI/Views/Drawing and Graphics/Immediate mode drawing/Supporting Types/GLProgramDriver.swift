//
// GLProgramDriver.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@preconcurrency
import OpenGLAD

/// One programmable stage of a program.
enum ShaderStage : Sendable {
    case vertex
    case fragment
    case geometry
}

/// The OpenGL program calls that ``ShaderCache`` needs, behind a seam so tests can run without a context.
///
/// Ids are `Int`. The system driver narrows them to `GLuint` and `GLint` at the call.
@MainActor
protocol GLProgramDriver {

    /// Compiles one stage and returns its shader id.
    ///
    /// - Throws: `shaderCompilation(log)` with the info log.
    func compile(_ stage: ShaderStage, source: String) throws(RenderingError) -> Int

    /// Links compiled stages into a program and returns its id. The stages are deleted afterwards, whether linking succeeds or not.
    ///
    /// - Throws: `shaderLink(log)` with the info log.
    func link(_ shaders: [Int]) throws(RenderingError) -> Int

    /// Deletes a shader that was compiled but never linked.
    func deleteShader(_ shader: Int)

    /// The location of a uniform, or `-1` when the program has no active uniform of that name.
    func uniformLocation(program: Int, name: String) -> Int

    /// Makes `program` current.
    func use(program: Int)

    /// Deletes `program`.
    func delete(program: Int)

    /// Uploads one uniform value of the current program. This is the only place values narrow to `GLfloat` and `GLint`.
    func setUniform(_ value: ShaderUniforms.Value, at location: Int)
}

/// The driver that talks to the current OpenGL context through glad.
@MainActor
struct GLSystemProgramDriver : GLProgramDriver {

    init() {}

    func compile(_ stage: ShaderStage, source: String) throws(RenderingError) -> Int {
        let type: Int32
        let name: String
        switch stage {
        case .vertex: (type, name) = (GL_VERTEX_SHADER, "vertex")
        case .fragment: (type, name) = (GL_FRAGMENT_SHADER, "fragment")
        case .geometry: (type, name) = (GL_GEOMETRY_SHADER, "geometry")
        }
        let shader = glad_glCreateShader(GLenum(type))
        guard shader != 0 else {
            throw .shaderCompilation("\(name): the driver could not create a shader object")
        }
        source.withCString { pointer in
            var text: UnsafePointer<GLchar>? = pointer
            glad_glShaderSource(shader, 1, &text, nil)
        }
        glad_glCompileShader(shader)
        var status: GLint = 0
        glad_glGetShaderiv(shader, GLenum(GL_COMPILE_STATUS), &status)
        guard status == GL_TRUE else {
            let log = infoLog(length: { glad_glGetShaderiv(shader, GLenum(GL_INFO_LOG_LENGTH), &$0) }) { length, buffer in
                glad_glGetShaderInfoLog(shader, length, nil, buffer)
            }
            glad_glDeleteShader(shader)
            throw .shaderCompilation("\(name): \(log)")
        }
        return Int(shader)
    }

    func link(_ shaders: [Int]) throws(RenderingError) -> Int {
        let program = glad_glCreateProgram()
        defer { shaders.forEach { glad_glDeleteShader(GLuint($0)) } }
        guard program != 0 else {
            throw .shaderLink("the driver could not create a program object")
        }
        shaders.forEach { glad_glAttachShader(program, GLuint($0)) }
        glad_glLinkProgram(program)
        var status: GLint = 0
        glad_glGetProgramiv(program, GLenum(GL_LINK_STATUS), &status)
        guard status == GL_TRUE else {
            let log = infoLog(length: { glad_glGetProgramiv(program, GLenum(GL_INFO_LOG_LENGTH), &$0) }) { length, buffer in
                glad_glGetProgramInfoLog(program, length, nil, buffer)
            }
            glad_glDeleteProgram(program)
            throw .shaderLink(log)
        }
        return Int(program)
    }

    func deleteShader(_ shader: Int) {
        glad_glDeleteShader(GLuint(shader))
    }

    func uniformLocation(program: Int, name: String) -> Int {
        Int(glad_glGetUniformLocation(GLuint(program), name))
    }

    func use(program: Int) {
        glad_glUseProgram(GLuint(program))
    }

    func delete(program: Int) {
        glad_glDeleteProgram(GLuint(program))
    }

    func setUniform(_ value: ShaderUniforms.Value, at location: Int) {
        let location = GLint(location)
        func floats(_ values: [Double]) -> [GLfloat] { values.map { GLfloat($0) } }
        switch value {
        case .float(let x):
            glad_glUniform1f(location, GLfloat(x))
        case .vec2(let x, let y):
            glad_glUniform2f(location, GLfloat(x), GLfloat(y))
        case .vec3(let x, let y, let z):
            glad_glUniform3f(location, GLfloat(x), GLfloat(y), GLfloat(z))
        case .vec4(let x, let y, let z, let w):
            glad_glUniform4f(location, GLfloat(x), GLfloat(y), GLfloat(z), GLfloat(w))
        case .mat3(let values):
            glad_glUniformMatrix3fv(location, 1, GLboolean(GL_FALSE), floats(values))
        case .mat4(let values):
            glad_glUniformMatrix4fv(location, 1, GLboolean(GL_FALSE), floats(values))
        case .int(let x):
            glad_glUniform1i(location, GLint(x))
        case .ivec2(let x, let y):
            glad_glUniform2i(location, GLint(x), GLint(y))
        case .sampler(let unit):
            glad_glUniform1i(location, GLint(unit))
        case .floatArray(let values):
            glad_glUniform1fv(location, GLsizei(values.count), floats(values))
        case .vec4Array(let values):
            glad_glUniform4fv(location, GLsizei(values.count / 4), floats(values))
        }
    }

    /// Reads an info log of the length the driver reports.
    private func infoLog(length query: (inout GLint) -> Void, read: (GLsizei, UnsafeMutablePointer<GLchar>) -> Void) -> String {
        var length: GLint = 0
        query(&length)
        guard length > 1 else { return "" }
        var buffer = [GLchar](repeating: 0, count: Int(length))
        read(length, &buffer)
        return String(decoding: buffer.prefix(Int(length) - 1).map { UInt8(bitPattern: $0) }, as: UTF8.self)
    }
}
