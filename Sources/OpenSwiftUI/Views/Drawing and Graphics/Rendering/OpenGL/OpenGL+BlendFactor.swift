//
// OpenGL+BlendFactor.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

extension Rendering.OpenGL {
  /// A blend factor of `glBlendFuncSeparate`.
  enum BlendFactor: Equatable, Hashable, Sendable {
    case zero
    case one
    case sourceColor
    case oneMinusSourceColor
    case sourceAlpha
    case oneMinusSourceAlpha
    case destinationColor
    case destinationAlpha
    case oneMinusDestinationAlpha
  }
}
