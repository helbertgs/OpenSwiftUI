//
// OpenGL+BlendState.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

extension Rendering.OpenGL {
  /// Everything `glBlendFuncSeparate` and `glBlendEquation` take, for colors that are premultiplied and linear.
  struct BlendState: Equatable, Hashable, Sendable {
    var sourceRGB: Rendering.OpenGL.BlendFactor
    var destinationRGB: Rendering.OpenGL.BlendFactor
    var sourceAlpha: Rendering.OpenGL.BlendFactor
    var destinationAlpha: Rendering.OpenGL.BlendFactor
    var equation: Rendering.OpenGL.BlendEquation = .add

    /// Source-over for premultiplied colors.
    static let normal = Rendering.OpenGL.BlendState(
      sourceRGB: .one, destinationRGB: .oneMinusSourceAlpha, sourceAlpha: .one,
      destinationAlpha: .oneMinusSourceAlpha)
  }
}
