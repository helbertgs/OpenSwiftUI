//
// Software+Renderer+Filters.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import Foundation
import OpenSpatial

extension Software.Renderer.Engine {

    /// Draws a filtered sublist: `blur` and `shadow` are rendered, every other filter is reported as unsupported.
    mutating func drawFiltered(_ list: DisplayList, filter: GraphicsContext.Filter, _ state: Software.Renderer.State) throws(RenderingError) {
        switch filter.kind {
        case .blur(let radius, _):
            let sigma = Software.Filters.sigma(radius: radius, transform: state.transform)
            var inner = state
            inner.opacity = 1
            inner.blendMode = .normal
            guard sigma > 0 else {
                try draw(list, state)
                return
            }
            try drawGroup(list, state: inner, opacity: state.opacity, blendMode: state.blendMode,
                          margin: Software.Filters.expansion(of: filter, transform: state.transform)) { layer in
                Software.Filters.blur(&layer, sigma: sigma)
            }
        case .shadow(let color, let radius, let x, let y, let blendMode, let options):
            try drawShadow(list, color: color, radius: radius, x: x, y: y, blendMode: blendMode, options: options, filter: filter, state)
        default:
            throw .unsupported("filter \(filter.kind)")
        }
    }

    /// Draws the children's blurred, tinted, offset alpha and the children themselves.
    private mutating func drawShadow(
        _ list: DisplayList,
        color: Color,
        radius: Double,
        x: Double,
        y: Double,
        blendMode: GraphicsContext.BlendMode,
        options: GraphicsContext.ShadowOptions,
        filter: GraphicsContext.Filter,
        _ state: Software.Renderer.State
    ) throws(RenderingError) {
        if options.contains(.disablesGroup) || options.contains(.invertsAlpha) {
            throw .unsupported("shadow options \(options)")
        }
        var inner = state
        inner.opacity = 1
        inner.blendMode = .normal
        let margin = Software.Filters.expansion(of: filter, transform: state.transform)
        guard let (content, area) = try renderLayer(list, state: inner, margin: margin) else { return }

        let t = state.transform
        let origin = t.apply(to: Point3D(x: 0, y: 0))
        let moved = t.apply(to: Point3D(x: x, y: y))
        let dx = Int((moved.x - origin.x).rounded()), dy = Int((moved.y - origin.y).rounded())
        let sigma = Software.Filters.sigma(radius: radius, transform: t)
        let shadow = Software.Filters.shadowLayer(of: content, color: color.resolve(in: EnvironmentValues()), sigma: sigma, dx: dx, dy: dy)

        if options.contains(.shadowOnly) {
            composite(shadow, at: area, clip: state.clip, opacity: state.opacity, blendMode: blendMode)
        } else if options.contains(.shadowAbove) {
            composite(content, at: area, clip: state.clip, opacity: state.opacity, blendMode: state.blendMode)
            composite(shadow, at: area, clip: state.clip, opacity: state.opacity, blendMode: blendMode)
        } else {
            composite(shadow, at: area, clip: state.clip, opacity: state.opacity, blendMode: blendMode)
            composite(content, at: area, clip: state.clip, opacity: state.opacity, blendMode: state.blendMode)
        }
    }
}
