//
// OpenGL+ProgramDriver.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@preconcurrency import OpenGLAD

extension Rendering.OpenGL {
  /// The OpenGL program calls that ``ShaderCache`` needs, behind a seam so tests can run without a context.
  ///
  /// Ids are `Int`. The system driver narrows them to `GLuint` and `GLint` at the call.
  @MainActor
  protocol ProgramDriver {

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
}
