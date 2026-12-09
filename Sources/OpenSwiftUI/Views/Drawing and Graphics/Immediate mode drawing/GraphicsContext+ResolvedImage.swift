//
// GraphicsContext+ResolvedImage.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Jan 02, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

extension GraphicsContext {

    /// An image resolved to a particular environment.
    /// 
    /// You resolve an ``Image`` in preparation for drawing it into a context, either manually by calling ``resolve(_:)``, or automatically when calling ``draw(_:in:style:)`` or ``draw(_:at:anchor:)``. 
    /// The resolved image takes into account environment values like the display resolution and current color scheme.
    public struct ResolvedImage {

        // MARK: - Getting the image properties
        
        /// The size of the image.
        public var size: Size3D
        
        /// The distance from the top of the image to its baseline.
        public let baseline: Double
        
        /// An optional shading to fill the image with.
        public var shading: GraphicsContext.Shading?

        /// Creates a new resolved image with the given size, baseline, and shading.
        /// 
        /// - Parameter size: The size of the image.
        /// - Parameter baseline: The distance from the top of the image to its baseline.
        /// - Parameter shading: An optional shading to fill the image with.
        init(size: Size3D, baseline: Double, shading: GraphicsContext.Shading?) {
            self.size = size
            self.baseline = baseline
            self.shading = shading
        }

        /// The pixels and how to draw them, or `nil` when the image has none.
        var resolved: Image.Resolved?

        init(resolved: Image.Resolved?, environment: EnvironmentValues) {
            self.resolved = resolved
            if let resolved {
                size = resolved.image.pointSize
                baseline = 0
                shading = resolved.options.isTemplate ? .foreground : nil
            } else {
                size = .zero
                baseline = 0
                shading = nil
            }
        }

        init(image: Image) {
            self.init(resolved: image.resolve(in: EnvironmentValues()), environment: EnvironmentValues())
        }
    }
}