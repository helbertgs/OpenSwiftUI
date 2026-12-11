//
// OpenGL+RenderingError.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

/// The failures of the OpenGL backend, as ``RenderingError/backend(_:)`` values.
extension RenderingError {

  private static func opengl(_ kind: String, _ message: String) -> RenderingError {
    .backend(BackendFailure(backend: "OpenGL", kind: kind, message: message))
  }

  /// A shader source was not found.
  static func shaderSourceMissing(_ path: String) -> RenderingError {
    opengl("shaderSourceMissing", path)
  }

  /// A shader failed to compile.
  static func shaderCompilation(_ log: String) -> RenderingError {
    opengl("shaderCompilation", log)
  }

  /// A program failed to link.
  static func shaderLink(_ log: String) -> RenderingError { opengl("shaderLink", log) }

  /// An OpenGL framebuffer is incomplete.
  static func framebufferIncomplete(_ status: Int) -> RenderingError {
    opengl("framebufferIncomplete", String(status))
  }

  /// A texture would be larger than the GPU allows.
  static func textureTooLarge(width: Int, height: Int) -> RenderingError {
    opengl("textureTooLarge", "\(width)x\(height)")
  }

  /// The graphics function loader failed after the context was made current.
  static var glLoaderFailed: RenderingError {
    opengl("glLoaderFailed", "gladLoaderLoadGL() returned 0")
  }

  /// The path of a `shaderSourceMissing` failure, or `nil` for any other error.
  var missingShaderPath: String? {
    guard case .backend(let failure) = self, failure.backend == "OpenGL",
      failure.kind == "shaderSourceMissing"
    else { return nil }
    return failure.message
  }
}
