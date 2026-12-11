//
// _TupleScene.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Apr 21, 2022.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A Scene created from a swift tuple of Scene values.
@frozen public struct _TupleScene<T>: @unchecked Sendable {
    // MARK: - Checking characteristics.

    /// The value of the tuple scene.
    public let value: T

    // MARK: - Creating a tuple scene.

    /// Creates a tuple scene instance with the given value.
    ///
    /// - Parameter value: The value to initialize the tuple scene with.
    @inlinable public init(_ value: T) {
        self.value = value
    }
}

extension _TupleScene: Scene {
    /// The type of scene body.
    public var body: Never { fatalError() }

    /// Creates the scene representation of this scene.
    ///
    /// - Parameters:
    ///   - scene: The scene to create.
    ///   - inputs: The inputs for the scene.
    /// - Returns: The outputs of the scene.
    public static func _makeScene(scene: _GraphValue<_TupleScene<T>>, inputs: _SceneInputs)
        -> _SceneOutputs
    {
        let graph = scene.projectedValue.graph

        // One child attribute per element of the tuple, so a change in one element re-evaluates only that child.
        // `@SceneBuilder` fixes the number of elements, so it is read once, when the scene is built.
        let count = Mirror(reflecting: scene.wrappedValue.value).children.count
        var children: [_SceneOutputs] = []
        for index in 0 ..< count {
            func build<S: Scene>(_: S) -> _SceneOutputs {
                let child = graph.rule(name: "\(S.self).tuple[\(index)]") { () -> S in
                    Mirror(reflecting: scene.wrappedValue.value).children.dropFirst(index).first!.value as! S
                }
                return S._makeScene(scene: _GraphValue(attribute: child), inputs: inputs)
            }
            let first = Mirror(reflecting: scene.wrappedValue.value).children.dropFirst(index).first!
                .value
            guard let childScene = first as? any Scene else { continue }
            children.append(build(childScene))
        }

        // The entries of the tuple are the entries of its children, in order.
        let entries = graph.rule(name: "tuple.entries") { () -> [SceneEntry] in
            children.flatMap(\.entries.wrappedValue)
        }
        return _SceneOutputs(graph: graph, inputs: inputs, name: "tuple", entries: entries)
    }
}
