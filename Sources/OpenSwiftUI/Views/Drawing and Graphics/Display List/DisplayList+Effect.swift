//
// DisplayList+Effect.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import OpenSpatial

extension DisplayList {

    /// A state change that applies to every item of a sublist.
    enum Effect : Equatable, Sendable {
        /// Changes nothing.
        case identity
        /// Multiplies the alpha of the sublist.
        case opacity(Double)
        /// Composites the sublist with the given blend mode.
        case blendMode(GraphicsContext.BlendMode)
        /// Restricts the sublist to a path, already in the root space of the recording.
        case clip(Path, FillStyle, GraphicsContext.ClipOptions)
        /// Restricts the sublist to the coverage of another list. `.inverse` keeps what the mask leaves out.
        case mask(DisplayList, GraphicsContext.ClipOptions)
        /// Maps the sublist's local space into the parent's space.
        case transform(AffineTransform3D)
        /// Post-processes the rendered sublist.
        case filter(GraphicsContext.Filter)
        /// Renders the sublist as one flattened layer.
        case compositingGroup
    }
}
