//
// SceneBuilder.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Apr 21, 2022.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import OpenSpatial

/// A result builder for composing a collection of scenes into a single composite scene.
@resultBuilder public struct SceneBuilder {
    /// Builds a scene from a single content.
    ///
    /// - Parameter content: The content to build the scene from.
    /// - Returns: A scene built from the content.
    public static func buildBlock<Content: Scene>(_ content: Content) -> Content {
        content
    }

    /// Builds a scene from multiple contents.
    ///
    /// - Parameter content: The contents to build the scene from.
    /// - Returns: A scene built from the contents.
    public static func buildBlock<each Content>(_ content: repeat each Content) -> _TupleScene<
        (repeat each Content),
    > where repeat each Content: Scene {
        .init((repeat each content))
    }

    /// Builds an empty scene from a block containing no statements.
    public static func buildBlock() -> _EmptyScene {
        _EmptyScene()
    }

    /// Passes a single scene written as a child scene through unmodified.
    public static func buildExpression<Content: Scene>(_ content: Content) -> Content {
        content
    }

    /// Produces an optional scene for statements such as `if` without an `else`.
    public static func buildOptional<Content: Scene>(_ scene: Content?) -> Content? {
        scene
    }

    /// Produces a scene for statements guarded by `if #available`.
    public static func buildLimitedAvailability<Content: Scene>(_ scene: Content) -> Content {
        scene
    }
}

/// A scene that contains nothing; the result of an empty `@SceneBuilder` block.
public struct _EmptyScene: Scene {
    /// Creates an empty scene.
    public nonisolated init() {}

    public var body: Never { fatalError() }

    public static func _makeScene(scene: _GraphValue<_EmptyScene>, inputs: _SceneInputs)
        -> _SceneOutputs
    {
        let graph = scene.projectedValue.graph
        return _SceneOutputs(
            graph: graph, inputs: inputs, name: "empty",
            entries: graph.input(name: "empty.entries", [SceneEntry]()),
        )
    }
}

extension Optional: Scene where Wrapped: Scene {
    public var body: Never { fatalError() }

    public static func _makeScene(scene: _GraphValue<Wrapped?>, inputs: _SceneInputs) -> _SceneOutputs {
        let graph = scene.projectedValue.graph
        // The optional branch is decided when the scene is built; dynamic lists arrive with `SceneList`.
        guard scene.wrappedValue != nil else {
            return _EmptyScene._makeScene(
                scene: _GraphValue(attribute: graph.input(_EmptyScene())), inputs: inputs,
            )
        }
        let unwrapped = graph.rule(name: "\(Wrapped.self).unwrapped") { scene.wrappedValue! }
        return Wrapped._makeScene(scene: _GraphValue(attribute: unwrapped), inputs: inputs)
    }
}
