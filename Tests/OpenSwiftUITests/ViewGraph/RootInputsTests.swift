//
// RootInputsTests.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial
@testable import OpenSwiftUI
import Testing

@MainActor @Suite("RootInputs")
struct RootInputsTests {
    @Test func `building root inputs does not trap`() {
        let graph = Graph()
        let environment = graph.input(EnvironmentValues())
        let inputs = _GraphInputs.makeRoot(graph: graph, environment: environment, transaction: Transaction())

        #expect(inputs.accentColor.wrappedValue == nil)
        #expect(inputs.tintColor.wrappedValue == nil)
        #expect(inputs.horizontalSizeClass.wrappedValue == nil)
        #expect(inputs.verticalSizeClass.wrappedValue == nil)
        #expect(inputs.isEnabled.wrappedValue)
        #expect(inputs.time.wrappedValue == 0)
        #expect(inputs.isHoverEffectEnabled.wrappedValue)
        #expect(!inputs.isPresentingContextMenu.wrappedValue)
        #expect(inputs.defaultPadding.wrappedValue == EdgeInsets())
        #expect(inputs.phase.wrappedValue == .inserted)
        #expect(inputs.pixelLength.wrappedValue > 0)
        #expect(inputs.containerShape.wrappedValue.context.id == .viewGraphHost)
        #expect(inputs.cachedEnvironment.value.environment.index == environment.index)
    }

    @Test func `derived inputs follow the environment`() {
        let graph = Graph()
        let environment = graph.input(EnvironmentValues())
        let inputs = _GraphInputs.makeRoot(graph: graph, environment: environment, transaction: Transaction())
        #expect(inputs.colorScheme.wrappedValue == .light)

        environment.set(ColorSchemeKey.self, to: .dark)
        graph.flushPendingChanges()

        #expect(inputs.colorScheme.wrappedValue == .dark)
    }

    @Test func `view inputs read the environment and the size`() {
        let graph = Graph()
        var values = EnvironmentValues()
        values.layoutDirection = .rightToLeft
        let environment = graph.input(values)
        let base = _GraphInputs.makeRoot(graph: graph, environment: environment, transaction: Transaction())
        let inputs = _ViewInputs.makeRoot(base: base, size: Size3D(width: 100, height: 50))

        #expect(inputs.position.wrappedValue == .zero)
        #expect(inputs.size.wrappedValue == Size3D(width: 100, height: 50))
        #expect(inputs.proposal.wrappedValue == ProposedViewSize(width: 100, height: 50))
        #expect(inputs.environment.wrappedValue.layoutDirection == .rightToLeft)
        #expect(inputs.base.layoutDirection.wrappedValue == .rightToLeft)
    }
}
