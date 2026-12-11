//
// BackgroundTaskModifier.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 22, 2023.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Swift

@frozen
public struct BackgroundTaskModifier<Request, Response>: @MainActor SceneModifier {
    // MARK: - Property(ies).

    public let task: BackgroundTask<Request, Response>
    public let storage: Any

    // MARK: - Constructor(s).

    @inlinable public init(task: BackgroundTask<Request, Response>, storage: Any) {
        self.task = task
        self.storage = storage
    }

    // MARK: - Function(s).

    public func body(content _: Content) -> some Scene {
        fatalError()
    }

    public static func _makeScene(
        modifier: _GraphValue<BackgroundTaskModifier<Request, Response>>,
        inputs: _SceneInputs,
        body: (_Graph, _SceneInputs) -> _SceneOutputs,
    ) -> _SceneOutputs {
        // Declared but not applied yet: the scene passes through unchanged.
        body(_Graph(modifier.projectedValue.graph), inputs)
    }
}
