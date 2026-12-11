//
// _GraphInputs+Root.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

/// The appearance of a graph that has no platform appearance yet.
struct DefaultResolvedAppearance: _ResolvedAppearance {}

/// The container shape of a graph root: no clipping.
struct RootContainerShapeType: AnyContainerShapeType {}

@MainActor
extension _GraphInputs {
    /// Creates the inputs of a graph root, with a default for every attribute.
    ///
    /// The values that the environment carries (`colorScheme`, `layoutDirection`, `isEnabled`, `controlSize`,
    /// `openURL`, `pixelLength`) are rules over `environment`, so they follow it. Everything else is a plain input
    /// with a neutral value.
    ///
    /// - Parameters:
    ///   - graph: The graph that owns the attributes.
    ///   - environment: The root environment attribute.
    ///   - transaction: The transaction that starts the graph.
    static func makeRoot(
        graph: Graph, environment: Attribute<EnvironmentValues>,
        transaction: Transaction = Transaction(),
    ) -> _GraphInputs {
        let zeroPosition = graph.input(name: "containerShape.position", Point3D.zero)
        let zeroSize = graph.input(name: "containerShape.size", Size3D.zero)
        let containerShape = ContainerShapeData(
            type: RootContainerShapeType.self,
            shape: graph.input(name: "containerShape", Rectangle() as any Shape),
            context: ContainerShapeContext(
                id: .viewGraphHost,
                position: zeroPosition,
                size: zeroSize,
                childTransform: graph.input(name: "containerShape.transform", AffineTransform3D.identity),
            ),
        )
        return _GraphInputs(
            accentColor: graph.input(name: "accentColor", nil as Color?),
            allScrollableAxes: graph.input(name: "allScrollableAxes", Axis.Set()),
            cachedEnvironment: MutableBox(value: CachedEnvironment(environment: environment)),
            colorScheme: graph.rule(name: "colorScheme") { environment.wrappedValue.colorScheme },
            containerShape: graph.input(name: "containerShape", containerShape),
            controlSize: graph.rule(name: "controlSize") { environment.wrappedValue.controlSize },
            defaultPadding: graph.input(name: "defaultPadding", EdgeInsets()),
            environment: environment,
            horizontalSizeClass: graph.input(name: "horizontalSizeClass", nil as UserInterfaceSizeClass?),
            isDefaultStyleContext: true,
            isEnabled: graph.rule(name: "isEnabled") { environment.wrappedValue.isEnabled },
            isHoverEffectEnabled: graph.input(name: "isHoverEffectEnabled", true),
            isPresentingContextMenu: graph.input(name: "isPresentingContextMenu", false),
            layoutDirection: graph.rule(name: "layoutDirection") {
                environment.wrappedValue.layoutDirection
            },
            openURL: graph.rule(name: "openURL") { environment.wrappedValue.openURL },
            phase: graph.input(name: "phase", _GraphInputs.Phase.inserted),
            pixelLength: graph.rule(name: "pixelLength") { environment.wrappedValue.pixelLength },
            resolvedAppearance: graph.input(
                name: "resolvedAppearance", DefaultResolvedAppearance() as any _ResolvedAppearance,
            ),
            time: graph.input(name: "time", 0.0),
            tintColor: graph.input(name: "tintColor", nil as Color?),
            transaction: graph.input(name: "transaction", transaction),
            verticalSizeClass: graph.input(name: "verticalSizeClass", nil as UserInterfaceSizeClass?),
        )
    }
}
