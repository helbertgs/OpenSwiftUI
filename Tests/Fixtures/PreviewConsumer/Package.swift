// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "PreviewConsumer",
    products: [
        .library(name: "PreviewConsumer", targets: ["PreviewConsumer"]),
    ],
    dependencies: [
        .package(name: "OpenSwiftUI", path: "../../.."),
    ],
    targets: [
        .target(
            name: "PreviewFixtureData",
            resources: [.process("Resources")]
        ),
        .target(
            name: "PreviewConsumer",
            dependencies: [
                "PreviewFixtureData",
                .product(name: "OpenSwiftUI", package: "OpenSwiftUI"),
            ]
        ),
        .testTarget(
            name: "PreviewConsumerTests",
            dependencies: [
                "PreviewConsumer",
                "PreviewFixtureData",
                .product(name: "OpenSwiftUI", package: "OpenSwiftUI"),
            ]
        ),
    ]
)

#if os(macOS)
package.platforms = [.macOS(.v26)]
#endif
