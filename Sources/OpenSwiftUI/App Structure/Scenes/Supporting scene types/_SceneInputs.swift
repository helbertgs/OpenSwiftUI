//
// _SceneInputs.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Oct 11, 2023.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import OpenSpatial

/// The context that the `AppGraph` supplies to each `Scene` before calling `_makeScene`.
///
/// This is the scene-level equivalent of `_ViewInputs`, carrying the app's
/// environment (inherited by the scene's `ViewGraph`) and the initial
/// `ScenePhase` propagated by the `AppGraph`.
///
/// The environment is an `Attribute`, not a plain value, so that scene modifiers
/// (for example `.environment(_:_:)`) can derive a new environment attribute
/// from the inherited one and changes keep flowing down to the scene.
public struct _SceneInputs {
    /// The environment inherited by the scene's view graph.
    var environment: Attribute<EnvironmentValues>

    /// The initial scene phase propagated by the app graph.
    var phase: ScenePhase

    /// Creates scene inputs from an existing environment attribute.
    ///
    /// - Parameters:
    ///   - environment: The environment attribute to inherit.
    ///   - phase: The initial scene phase. Defaults to `.inactive`.
    init(environment: Attribute<EnvironmentValues>, phase: ScenePhase = .inactive) {
        self.environment = environment
        self.phase = phase
    }

    /// Creates scene inputs, storing `environment` as a new input attribute of `graph`.
    ///
    /// - Parameters:
    ///   - graph: The graph that will own the environment attribute.
    ///   - environment: The environment to inherit. Defaults to an empty environment.
    ///   - phase: The initial scene phase. Defaults to `.inactive`.
    @MainActor
    init(
        graph: Graph, environment: EnvironmentValues = EnvironmentValues(),
        phase: ScenePhase = .inactive,
    ) {
        self.init(environment: graph.input(name: "environment", environment), phase: phase)
    }
}
