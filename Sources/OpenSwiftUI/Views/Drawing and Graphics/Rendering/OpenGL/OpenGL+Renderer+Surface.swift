//
// OpenGL+Renderer+Surface.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@preconcurrency import OpenGLAD

extension Rendering.OpenGL.Renderer: SurfaceRenderer {

  /// What the OpenGL renderer asks of its surface: a 3.3 core context with stencil, multisampling and sRGB.
  static let requirements = RenderRequirements(
    api: .openGL(major: 3, minor: 3), samples: 4, stencilBits: 8, sRGB: true)

  /// Loads the OpenGL functions for the current context.
  @MainActor
  static var loadFunctions: @MainActor () -> Bool = { gladLoaderLoadGL() != 0 }
}

/// The renderer a host uses unless it is given another one.
enum DefaultRenderer {

  /// Makes `surface` current, loads the OpenGL functions, and makes a renderer for its context.
  @MainActor
  static func make(for surface: any RenderSurface) throws(RenderingError) -> any SurfaceRenderer {
    try surface.makeCurrent()
    guard Rendering.OpenGL.Renderer.loadFunctions() else { throw .glLoaderFailed }
    return try Rendering.OpenGL.Renderer()
  }
}
