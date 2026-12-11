//
// _SceneInputs+Environment.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@MainActor
extension _SceneInputs {
    /// The inputs of the scene below a modifier that writes into the environment.
    ///
    /// The new environment is a rule over the inherited one and over the modifier, so changes of either keep flowing down.
    /// The rule forwards the whole inherited environment, so it must not use per-key tracking: writing a key reads it
    /// first, and tracking only that key would make the rule ignore changes to all the others.
    ///
    /// A window modifier passes the key it writes as `mark`: the outermost modifier of a key wins (as in SwiftUI), so one
    /// whose key an outer modifier already wrote leaves the environment as it is.
    func writingEnvironment<Modifier>(
        of modifier: _GraphValue<Modifier>,
        name: String,
        mark: ((Modifier) -> AnyKeyPath)? = nil,
        _ write: @escaping @MainActor (Modifier, inout EnvironmentValues) -> Void,
    ) -> _SceneInputs {
        let graph = modifier.projectedValue.graph
        let inherited = environment
        var result = self
        result.environment = graph.rule(name: name) {
            _GraphContext.withoutKeyTracking {
                var environment = inherited.wrappedValue
                if let mark {
                    let key = mark(modifier.wrappedValue)
                    guard !environment.windowModifierMarks.contains(key) else { return environment }
                    environment.windowModifierMarks.insert(key)
                }
                write(modifier.wrappedValue, &environment)
                return environment
            }
        }
        return result
    }
}
