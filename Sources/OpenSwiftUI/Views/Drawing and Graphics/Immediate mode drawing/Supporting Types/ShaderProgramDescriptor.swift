//
// ShaderProgramDescriptor.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

/// Names one built-in GLSL program: its folder under `Resources/Shaders/` and the uniforms it declares.
///
/// The folder holds `vertex.glsl`, `fragment.glsl` and, if needed, `geometry.glsl`. `reservedUniforms` is the exact set of
/// uniform names the sources declare. `ShaderUniformContractTests` keeps the two in sync.
struct ShaderProgramDescriptor : Hashable, Sendable {

    /// The top-level folder under `Resources/Shaders/`.
    enum Category : String, Hashable, Sendable {
        /// One program per `ShapeStyle`.
        case shapeStyle = "ShapeStyle"
        /// Reserved for `Material`.
        case material = "Material"
        /// Programs the renderer uses on its own.
        case `internal` = "Internal"
    }

    /// The top-level folder.
    let category: Category

    /// The program folder, such as `Color`.
    let name: String

    /// Every uniform name declared by the sources of this program.
    let reservedUniforms: [String]

    /// The path of the program folder below `Resources/Shaders/`, such as `ShapeStyle/Color`.
    var path: String {
        "\(category.rawValue)/\(name)"
    }
}

// MARK: - Built-in programs

extension ShaderProgramDescriptor {

    /// The uniforms every gradient program shares: the color stops.
    private static let stopUniforms = ["uStopCount", "uColors", "uLocations", "uSpread", "uLinearColor"]

    // MARK: ShapeStyle

    /// A solid color.
    static let color = ShaderProgramDescriptor(category: .shapeStyle, name: "Color", reservedUniforms: ["uProjection", "uColor"])

    /// An axial gradient.
    static let linearGradient = ShaderProgramDescriptor(
        category: .shapeStyle, name: "LinearGradient",
        reservedUniforms: ["uProjection", "uStart", "uEnd"] + stopUniforms
    )

    /// A radial or two-point radial gradient.
    static let radialGradient = ShaderProgramDescriptor(
        category: .shapeStyle, name: "RadialGradient",
        reservedUniforms: ["uProjection", "uStartCenter", "uStartRadius", "uEndCenter", "uEndRadius"] + stopUniforms
    )

    /// A conic or angular gradient.
    static let angularGradient = ShaderProgramDescriptor(
        category: .shapeStyle, name: "AngularGradient",
        reservedUniforms: ["uProjection", "uCenter", "uStartAngle", "uEndAngle", "uIsConic"] + stopUniforms
    )

    /// An elliptical gradient.
    static let ellipticalGradient = ShaderProgramDescriptor(
        category: .shapeStyle, name: "EllipticalGradient",
        reservedUniforms: ["uProjection", "uGradientTransform", "uStartRadius", "uEndRadius"] + stopUniforms
    )

    /// A bitmap repeated across the plane.
    static let imagePaint = ShaderProgramDescriptor(
        category: .shapeStyle, name: "ImagePaint",
        reservedUniforms: ["uProjection", "uImage", "uTextureTransform", "uSourceRect", "uOpacity", "uStraightAlpha", "uEncodedGray"]
    )

    // MARK: Internal

    /// A textured quad.
    static let image = ShaderProgramDescriptor(
        category: .internal, name: "Image",
        reservedUniforms: ["uProjection", "uImage", "uStraightAlpha", "uTint", "uIsTemplate", "uOpacity", "uEncodedGray"]
    )

    /// Glyph coverage from an atlas.
    static let text = ShaderProgramDescriptor(
        category: .internal, name: "Text",
        reservedUniforms: ["uProjection", "uAtlas", "uColor"]
    )

    /// One pass of a separable Gaussian blur.
    static let blur = ShaderProgramDescriptor(
        category: .internal, name: "Blur",
        reservedUniforms: ["uProjection", "uSource", "uDirection", "uSigma", "uRadius", "uChannels"]
    )

    /// A blend that fixed-function blending cannot express.
    static let blend = ShaderProgramDescriptor(
        category: .internal, name: "Blend",
        reservedUniforms: ["uProjection", "uSource", "uDestination", "uMode", "uOpacity", "uSourceOffset", "uDestinationOffset"]
    )

    /// A group composite: a source layer, an optional mask and an opacity.
    static let composite = ShaderProgramDescriptor(
        category: .internal, name: "Composite",
        reservedUniforms: ["uProjection", "uSource", "uMask", "uOpacity", "uInvertMask", "uOffset"]
    )

    /// Every built-in program.
    static let all: [ShaderProgramDescriptor] = [
        .color, .linearGradient, .radialGradient, .angularGradient, .ellipticalGradient, .imagePaint,
        .image, .text, .blur, .blend, .composite,
    ]

    /// The programs that evaluate color stops.
    static let gradients: [ShaderProgramDescriptor] = [.linearGradient, .radialGradient, .angularGradient, .ellipticalGradient]
}
