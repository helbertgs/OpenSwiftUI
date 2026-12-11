//
// OpenGL+BatchState.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

extension Rendering.OpenGL {
  /// The GL state that must stay the same inside one vertex batch.
  struct BatchState: Equatable, Hashable, Sendable {
    /// The linked program id.
    let program: Int
    /// The texture bound to unit 0, if any.
    let texture: Int?
    /// The blend state, or `nil` for no blending.
    let blend: Rendering.OpenGL.BlendState?
  }
}
