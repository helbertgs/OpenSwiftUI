//
// DisplayListRenderer.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import OpenSpatial

/// Why a backend could not render a display list.
enum RenderingError : Swift.Error, Equatable, Sendable {
    /// The backend does not implement something the list asks for.
    case unsupported(String)
    /// The size is zero, negative or not finite.
    case invalidSize(Size3D)
    /// A surface would be larger than the backend allows.
    case surfaceTooLarge(width: Int, height: Int)
    /// A shader source was not found.
    case shaderSourceMissing(String)
    /// A shader failed to compile.
    case shaderCompilation(String)
    /// A program failed to link.
    case shaderLink(String)
    /// An OpenGL framebuffer is incomplete.
    case framebufferIncomplete(Int)
    /// A texture would be larger than the GPU allows.
    case textureTooLarge(width: Int, height: Int)
}

/// A backend that draws a display list.
protocol DisplayListRenderer {
    /// Draws `list` on a surface of `size` points at `scale` device pixels per point.
    ///
    /// The requirement is `@MainActor` because the OpenGL backend owns GL objects. A backend that does not need the main actor
    /// (`Software.Renderer`) still satisfies it, and is still callable from any actor through its concrete type.
    @MainActor
    mutating func render(_ list: DisplayList, version: DisplayList.Version, size: Size3D, scale: Double) throws(RenderingError)
}

/// The state that every backend carries down the tree.
struct TraversalState<Clip> {
    /// Maps the current local space to device pixels.
    var transform: AffineTransform3D
    /// The clip, in whatever form the backend uses.
    var clip: Clip
    /// The alpha that content is multiplied by.
    var opacity: Double = 1
    /// The blend mode content is composited with.
    var blendMode: GraphicsContext.BlendMode = .normal

    /// The state at the root: `scale` device pixels per point.
    init(scale: Double, clip: Clip) {
        transform = .scale(x: scale, y: scale)
        self.clip = clip
    }

    /// The state inside `effect`, for the effects that only change the shared fields. Other effects leave the state as is.
    func pushing(_ effect: DisplayList.Effect) -> TraversalState {
        var state = self
        switch effect {
        case .transform(let t): state.transform = t.concatenating(transform)
        case .opacity(let x): state.opacity = opacity * min(max(x, 0), 1)
        case .blendMode(let mode): state.blendMode = mode
        default: break
        }
        return state
    }
}

/// Rules that the backends share when they walk a list.
enum DisplayListTraversal {
    /// The largest side of a temporary surface.
    static let maximumGroupSide = 16_384

    /// Validates the size and returns the pixel size of the surface.
    static func pixelSize(of size: Size3D, scale: Double, maximumSide: Int = 65_536) throws(RenderingError) -> (width: Int, height: Int) {
        guard size.width.isFinite, size.height.isFinite, scale.isFinite, size.width > 0, size.height > 0, scale > 0 else {
            throw .invalidSize(size)
        }
        let w = (size.width * scale).rounded(.up), h = (size.height * scale).rounded(.up)
        guard w <= Double(maximumSide), h <= Double(maximumSide), w * h <= Double(1 << 28) else {
            throw .surfaceTooLarge(width: Int(min(w, 1e9)), height: Int(min(h, 1e9)))
        }
        return (Int(w), Int(h))
    }

    /// The device-space bounds of everything in `list`, or `nil` when it draws nothing.
    static func deviceBounds(of list: DisplayList, transform: AffineTransform3D, margin: Double = 0) -> Rect3D? {
        var result: Rect3D?
        func add(_ r: Rect3D) {
            guard !r.isNull, r.minX.isFinite, r.minY.isFinite else { return }
            let rect = r.insetBy(dx: -margin, dy: -margin)
            guard let c = result else { result = rect; return }
            let x0 = min(c.minX, rect.minX), y0 = min(c.minY, rect.minY)
            let x1 = max(c.maxX, rect.maxX), y1 = max(c.maxY, rect.maxY)
            result = Rect3D(x: x0, y: y0, width: x1 - x0, height: y1 - y0)
        }
        for item in list.items {
            switch item.value {
            case .empty: break
            case .content: add(transform.apply(to: item.frame))
            case .effect(let effect, let sub):
                var t = transform
                if case .transform(let m) = effect { t = m.concatenating(transform) }
                var m = margin
                if case .filter(let f) = effect { m += Software.Filters.expansion(of: f, transform: transform) }
                if let r = deviceBounds(of: sub, transform: t, margin: m) { add(r) }
            }
        }
        return result
    }
}
