//
// Never.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Apr 21, 2022.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Swift

public extension Never {
    // MARK: - Type Alias.

    typealias Body = Never

    // MARK: - Property(ies).

    var body: Never { fatalError() }
}

extension Never: Commands {}
extension Never: View {
    public static func _makeView(view _: _GraphValue<Never>, inputs _: _ViewInputs) -> _ViewOutputs {
        fatalError()
    }
}

extension Never: WidgetConfiguration {}
extension Never: Widget {}

extension Never: Scene {
    public static func _makeScene(scene _: _GraphValue<Never>, inputs _: _SceneInputs) -> _SceneOutputs {
        fatalError()
    }
}

extension Never: ShapeStyle {
    public typealias Resolved = Never

    /// Evaluate to a resolved shape style given the current `environment`.
    public func resolve(in _: EnvironmentValues) -> Self.Resolved {
        fatalError()
    }
}
