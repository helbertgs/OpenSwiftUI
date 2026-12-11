//
// OpenGL+BlendMapping.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

extension Rendering.OpenGL {
  /// How a blend mode is drawn on the GPU.
  enum BlendMapping: Equatable, Sendable {
    /// Fixed-function blending is enough.
    case state(Rendering.OpenGL.BlendState)
    /// The mode needs the destination in a shader: render to a layer and combine with `Internal/Blend`.
    case requiresBlendProgram
  }
}
