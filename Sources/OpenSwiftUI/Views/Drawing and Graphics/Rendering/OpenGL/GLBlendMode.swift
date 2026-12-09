//
// GLBlendMode.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

/// A blend factor of `glBlendFuncSeparate`.
enum GLBlendFactor : Equatable, Hashable, Sendable {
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

/// The combine function of `glBlendEquation`.
enum GLBlendEquation : Equatable, Hashable, Sendable {
    case add
}

/// Everything `glBlendFuncSeparate` and `glBlendEquation` take, for colors that are premultiplied and linear.
struct GLBlendState : Equatable, Hashable, Sendable {
    var sourceRGB: GLBlendFactor
    var destinationRGB: GLBlendFactor
    var sourceAlpha: GLBlendFactor
    var destinationAlpha: GLBlendFactor
    var equation: GLBlendEquation = .add

    /// Source-over for premultiplied colors.
    static let normal = GLBlendState(sourceRGB: .one, destinationRGB: .oneMinusSourceAlpha, sourceAlpha: .one, destinationAlpha: .oneMinusSourceAlpha)
}

/// How a blend mode is drawn on the GPU.
enum GLBlendMapping : Equatable, Sendable {
    /// Fixed-function blending is enough.
    case state(GLBlendState)
    /// The mode needs the destination in a shader: render to a layer and combine with `Internal/Blend`.
    case requiresBlendProgram
}

/// Maps a `BlendMode` to GL blend state. The mapping is pure, so tests need no context.
enum GLBlendMode {

    /// The GL state for `mode`, or `.requiresBlendProgram`.
    ///
    /// `multiply` is `(DST_COLOR, ONE_MINUS_SRC_ALPHA)`, which equals the W3C formula where the destination is opaque.
    /// `screen` is `(ONE, ONE_MINUS_SRC_COLOR)` and `plusLighter` is `(ONE, ONE)`, with the same limit.
    static func mapping(for mode: GraphicsContext.BlendMode) -> GLBlendMapping {
        func state(_ s: GLBlendFactor, _ d: GLBlendFactor, _ sa: GLBlendFactor, _ da: GLBlendFactor) -> GLBlendMapping {
            .state(GLBlendState(sourceRGB: s, destinationRGB: d, sourceAlpha: sa, destinationAlpha: da))
        }
        switch mode {
        case .normal: return .state(.normal)
        case .plusLighter: return state(.one, .one, .one, .one)
        case .multiply: return state(.destinationColor, .oneMinusSourceAlpha, .one, .oneMinusSourceAlpha)
        case .screen: return state(.one, .oneMinusSourceColor, .one, .oneMinusSourceAlpha)
        case .clear: return state(.zero, .zero, .zero, .zero)
        case .copy: return state(.one, .zero, .one, .zero)
        case .sourceIn: return state(.destinationAlpha, .zero, .destinationAlpha, .zero)
        case .sourceOut: return state(.oneMinusDestinationAlpha, .zero, .oneMinusDestinationAlpha, .zero)
        case .sourceAtop: return state(.destinationAlpha, .oneMinusSourceAlpha, .destinationAlpha, .oneMinusSourceAlpha)
        case .destinationOver: return state(.oneMinusDestinationAlpha, .one, .oneMinusDestinationAlpha, .one)
        case .destinationIn: return state(.zero, .sourceAlpha, .zero, .sourceAlpha)
        case .destinationOut: return state(.zero, .oneMinusSourceAlpha, .zero, .oneMinusSourceAlpha)
        case .destinationAtop: return state(.oneMinusDestinationAlpha, .sourceAlpha, .oneMinusDestinationAlpha, .sourceAlpha)
        case .xor: return state(.oneMinusDestinationAlpha, .oneMinusSourceAlpha, .oneMinusDestinationAlpha, .oneMinusSourceAlpha)
        default: return .requiresBlendProgram
        }
    }
}
