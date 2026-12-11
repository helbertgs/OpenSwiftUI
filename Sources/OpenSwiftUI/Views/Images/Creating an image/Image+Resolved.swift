//
// Image+Resolved.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import Foundation
import OpenSpatial

/// A provider that wraps another provider and changes how it is drawn.
protocol ImageProviderModifier {
    var base: Image.AnyImageProviderBox { get }
}

extension Image.AntialiasedProvider: ImageProviderModifier {}
extension Image.DynamicRangeProvider: ImageProviderModifier {}
extension Image.InterpolationProvider: ImageProviderModifier {}
extension Image.RenderingModeProvider: ImageProviderModifier {}
extension Image.ResizableProvider: ImageProviderModifier {}
extension Image.SymbolColorRenderingModeProvider: ImageProviderModifier {}
extension Image.SymbolRenderingModeProvider: ImageProviderModifier {}
extension Image.SymbolVariableValueModeProvider: ImageProviderModifier {}

extension Image {
    /// A provider that holds a decoded or rendered bitmap.
    final class GraphicsImageProvider {
        let image: GraphicsImage
        let label: Text?
        let decorative: Bool

        init(image: GraphicsImage, label: Text? = nil, decorative: Bool = false) {
            self.image = image
            self.label = label
            self.decorative = decorative
        }
    }

    /// An image with its pixels, ready to draw.
    struct Resolved {
        /// The pixels.
        var image: GraphicsImage
        /// The accessibility label, if any.
        var label: Text?
        /// Whether the image is decorative.
        var decorative: Bool
        /// What the modifiers around the image ask for.
        var options = Image.DrawingOptions()
    }

    /// Creates an image from pixels. Internal: no public pixel API exists (D-9).
    init(graphicsImage: GraphicsImage, label: Text? = nil, decorative: Bool = false) {
        self.init(
            provider: ImageProviderBox(
                provider: GraphicsImageProvider(image: graphicsImage, label: label, decorative: decorative),
            ),
        )
    }

    /// The innermost provider, with the modifiers on the way (outermost first).
    func unwrapped() -> (leaf: AnyImageProviderBox, modifiers: [any ImageProviderModifier]) {
        var current = provider
        var modifiers: [any ImageProviderModifier] = []
        while let box = current as? any ProviderBoxProtocol,
              let modifier = box.anyProvider as? any ImageProviderModifier
        {
            modifiers.append(modifier)
            current = modifier.base
        }
        return (current, modifiers)
    }

    /// The pixels of the image, or `nil` when it has none (a missing file, or a symbol).
    func resolve(in environment: EnvironmentValues) -> Resolved? {
        let (leaf, modifiers) = unwrapped()
        guard var resolved = resolveLeaf(leaf, in: environment) else { return nil }
        resolved.options = Image.drawingOptions(from: modifiers)
        return resolved
    }

    private func resolveLeaf(_ leaf: AnyImageProviderBox, in environment: EnvironmentValues)
        -> Resolved?
    {
        guard let box = leaf as? any ProviderBoxProtocol else { return nil }
        switch box.anyProvider {
        case let p as GraphicsImageProvider:
            return Resolved(image: p.image, label: p.label, decorative: p.decorative)
        case let p as DataImageProviderBox:
            let image = p.image
            return image.isEmpty ? nil : Resolved(image: image, label: nil, decorative: true)
        case let p as NamedImageProvider:
            guard case let .bundle(bundle) = p.location,
                  let image = NamedImageLoader.load(name: p.name, in: bundle)
            else { return nil }
            return Resolved(image: image, label: p.label, decorative: p.decorative)
        case let p as RenderedImageProviderBox:
            return p.resolve(scale: environment.displayScale)
        default:
            return nil
        }
    }
}

extension Image.RenderedImageProviderBox {
    /// The drawn bitmap at `scale`. The drawing closure runs on the first request for each scale.
    func resolve(scale: Double) -> Image.Resolved? {
        let scale = scale.isFinite && scale > 0 ? scale : 1
        if let cached = cache.withLock({ $0[scale] }) {
            return Image.Resolved(image: cached, label: label, decorative: label == nil)
        }
        let list = GraphicsContext.record(size: size, renderer)
        let host = ImageRendererHost(size: size, scale: scale, isOpaque: opaque, colorMode: colorMode)
        let image = (try? host.rasterize(list)) ?? GraphicsImage.empty(scale: scale)
        cache.withLock { $0[scale] = image }
        return Image.Resolved(image: image, label: label, decorative: label == nil)
    }
}

/// Lets code read the provider of an `ImageProviderBox<_>` without knowing its type.
protocol ProviderBoxProtocol {
    var anyProvider: Any { get }
}

extension Image.ImageProviderBox: ProviderBoxProtocol {
    var anyProvider: Any { provider }
}
