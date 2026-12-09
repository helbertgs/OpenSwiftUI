//
// DisplayList+Content.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 07, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import OpenSpatial

extension DisplayList {

    /// Something that paints pixels.
    struct Content : Equatable, Sendable {

        /// What is painted.
        public var value: Value

        /// The version at which this content was recorded.
        public var seed: Version

        /// Creates content with the given value and seed.
        public init(_ value: Value, seed: Version = .next()) {
            self.value = value
            self.seed = seed
        }

        /// The kinds of content. Images and text are added with the stories that render them.
        public enum Value : Equatable, Sendable {
            /// A flat color over the item's frame.
            case color(Color.Resolved)
            /// A path, filled or stroked with a shading, in the item's local space.
            case shape(Path, GraphicsContext.ResolvedShading, PathDrawingStyle)
            /// A bitmap drawn into a destination.
            case image(GraphicsImage, ImageDrawing)
            /// Laid-out text. `origin` is the top-left corner of the layout in user space.
            case text(GraphicsContext.ResolvedText, origin: Point3D)
        }
    }
}
