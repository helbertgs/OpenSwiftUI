//
// OpenGL+BlendMode.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

extension Rendering.OpenGL {
  /// Maps a `BlendMode` to GL blend state. The mapping is pure, so tests need no context.
  enum BlendMode {

    /// The GL state for `mode`, or `.requiresBlendProgram`.
    ///
    /// `multiply` is `(DST_COLOR, ONE_MINUS_SRC_ALPHA)`, which equals the W3C formula where the destination is opaque.
    /// `screen` is `(ONE, ONE_MINUS_SRC_COLOR)` and `plusLighter` is `(ONE, ONE)`, with the same limit.
    static func mapping(for mode: GraphicsContext.BlendMode) -> Rendering.OpenGL.BlendMapping {
      func state(_ s: Rendering.OpenGL.BlendFactor, _ d: Rendering.OpenGL.BlendFactor, _ sa: Rendering.OpenGL.BlendFactor, _ da: Rendering.OpenGL.BlendFactor)
        -> Rendering.OpenGL.BlendMapping
      {
        .state(Rendering.OpenGL.BlendState(sourceRGB: s, destinationRGB: d, sourceAlpha: sa, destinationAlpha: da))
      }
      switch mode {
      case .normal: return .state(.normal)
      case .plusLighter: return state(.one, .one, .one, .one)
      case .multiply:
        return state(.destinationColor, .oneMinusSourceAlpha, .one, .oneMinusSourceAlpha)
      case .screen: return state(.one, .oneMinusSourceColor, .one, .oneMinusSourceAlpha)
      case .clear: return state(.zero, .zero, .zero, .zero)
      case .copy: return state(.one, .zero, .one, .zero)
      case .sourceIn: return state(.destinationAlpha, .zero, .destinationAlpha, .zero)
      case .sourceOut:
        return state(.oneMinusDestinationAlpha, .zero, .oneMinusDestinationAlpha, .zero)
      case .sourceAtop:
        return state(.destinationAlpha, .oneMinusSourceAlpha, .destinationAlpha, .oneMinusSourceAlpha)
      case .destinationOver:
        return state(.oneMinusDestinationAlpha, .one, .oneMinusDestinationAlpha, .one)
      case .destinationIn: return state(.zero, .sourceAlpha, .zero, .sourceAlpha)
      case .destinationOut: return state(.zero, .oneMinusSourceAlpha, .zero, .oneMinusSourceAlpha)
      case .destinationAtop:
        return state(.oneMinusDestinationAlpha, .sourceAlpha, .oneMinusDestinationAlpha, .sourceAlpha)
      case .xor:
        return state(
          .oneMinusDestinationAlpha, .oneMinusSourceAlpha, .oneMinusDestinationAlpha,
          .oneMinusSourceAlpha)
      default: return .requiresBlendProgram
      }
    }
  }
}
