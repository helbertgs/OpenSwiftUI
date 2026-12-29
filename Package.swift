// swift-tools-version: 6.4
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription
import CompilerPluginSupport

let package = Package(
    name: "OpenSwiftUI",
    products: [
        .library(
            name: "OpenSwiftUI",
            targets: ["OpenSwiftUI"]
        ),
        .executable(
            name: "OpenSwiftUISample",
            targets: ["OpenSwiftUISample"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/OpenCombine/OpenCombine.git", branch: "master"),
        .package(url: "https://github.com/helbertgs/OpenFreeType", branch: "main"),
        .package(url: "https://github.com/helbertgs/OpenGLAD", branch: "main"),
        .package(url: "https://github.com/helbertgs/OpenGLFW", branch: "main"),
        .package(url: "https://github.com/helbertgs/OpenSpatial", branch: "main"),
        .package(url: "https://github.com/helbertgs/OpenSTB", branch: "main"),

        // .package(url: "https://github.com/swiftlang/swift-docc-plugin", from: "1.1.0"),
        // .package(url: "https://github.com/realm/SwiftLint.git", from: "0.54.0"),
        // .package(url: "https://github.com/nicklockwood/SwiftFormat.git", from: "0.64.8"),
        .package(url: "https://github.com/swiftlang/swift-syntax", branch: "main"),
    ],
    targets: [
        .macro(
            name: "OpenSwiftUIMacros", 
            dependencies: [
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SwiftSyntaxBuilder", package: "swift-syntax"),
                .product(name: "SwiftSyntaxMacros", package: "swift-syntax"),
                .product(name: "SwiftCompilerPlugin", package: "swift-syntax")
            ]
        ),
        .target(
            name: "OpenSwiftUI",
            dependencies: [
                .product(name: "OpenCombine", package: "OpenCombine"),
                .product(name: "OpenFreeType", package: "OpenFreeType"),
                .product(name: "OpenGLAD", package: "OpenGLAD"),
                .product(name: "OpenGLFW", package: "OpenGLFW"),
                .product(name: "OpenHarfBuzz", package: "OpenFreeType"),
                .product(name: "OpenSpatial", package: "OpenSpatial"),
                .product(name: "OpenSTB", package: "OpenSTB"),
                "OpenSwiftUIMacros"
            ],
            exclude: [
                "./App Structure/App Organization/README.md",
                "./App Structure/Modal Presentations/README.md",
                "./App Structure/Navigation/README.md",
                "./App Structure/Scenes/README.md",
                "./App Structure/Search/README.md",
                "./App Structure/Toolbars/README.md",
                "./App Structure/Windows/README.md",
                "./Data and Storage/Environment Values/README.md",
                "./Data and Storage/Model Data/README.md",
                "./Data and Storage/Persistent Storage/README.md",
                "./Data and Storage/Preferences/README.md",
                "./Event Handling/Gestures/README.md",
                "./Event Handling/Input Events/README.md",
                "./Event Handling/System Events/README.md",
                "./View Layout/Layout Adjustments/README.md",
                "./View Layout/Layout Fundamentals/README.md",
            ],
            resources: [
                // `.copy`, not `.process`: `.process` flattens folders and the many `vertex.glsl` files would collide.
                .copy("Resources/Shaders")
            ],
            plugins: [
                // .plugin(name: "SwiftLintBuildToolPlugin", package: "SwiftLint")
            ]
        ),
        .testTarget(
            name: "OpenSwiftUITests",
            dependencies: [
                "OpenSwiftUI",
                "OpenSwiftUIMacros",
                .product(name: "SwiftParser", package: "swift-syntax"),
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SwiftSyntaxMacroExpansion", package: "swift-syntax"),
                .product(name: "SwiftSyntaxMacros", package: "swift-syntax"),
            ],
            exclude: [
                "./Rendering/Golden/macos/blend.rgba",
                "./Rendering/Golden/macos/clips.rgba",
                "./Rendering/Golden/macos/effects.rgba",
                "./Rendering/Golden/macos/gradients.rgba",
                "./Rendering/Golden/macos/groups-mask.rgba",
                "./Rendering/Golden/macos/groups-opacity.rgba",
                "./Rendering/Golden/macos/hello-world-ink.rgba",
                "./Rendering/Golden/macos/hello-world.rgba",
                "./Rendering/Golden/macos/rendering-demo.rgba",
                "./Rendering/Golden/macos/shapes.rgba",
                "./Rendering/Golden/macos/text.rgba",
            ],  
            resources: [
                .copy("Resources")
            ]
        ),
        .executableTarget(
            name: "OpenSwiftUISample",
            dependencies: ["OpenSwiftUI"],
            swiftSettings: [
                .unsafeFlags([ "-parse-as-library" ])
            ],
            plugins: [
                // .plugin(name: "SwiftLintBuildToolPlugin", package: "SwiftLint")
            ]
        ),
    ]
)

#if os(macOS)
package.platforms = [.macOS(.v26)]
#endif
