//
// ContainerOutputs.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

/// A reference that is filled after the attributes that need it exist (a rule reads it only when it runs).
@MainActor
final class Forward<Value> {
    var value: Value?
}

@MainActor
extension _ViewOutputs {
    /// Builds the outputs of a container (a stack, or several views outside any stack).
    ///
    /// The dataflow, with `content` expanding into children `c0 ... cn`:
    ///
    /// ```
    /// content ──> children (built, then reused while the structure is the same)
    /// children ──> computers: [LayoutComputer]
    /// computers ──> layoutComputer          (parent reads it: size for a proposal)
    /// computers + inputs.proposal + inputs.position + arrangement ──> placements
    /// placements ──> c_i.position, c_i.size, c_i.proposal   (the child's inputs)
    /// children displayLists ──> displayList (in declaration order: first is at the bottom)
    /// ```
    ///
    /// - Parameters:
    ///   - content: The container's content. A `TupleView`, `_ConditionalContent` or `AnyView` expands into children.
    ///   - arrangement: How the children are arranged.
    ///   - inputs: The inputs the container's parent prepared for it.
    static func makeContainer(
        content: Attribute<some View>,
        arrangement: Attribute<ContainerArrangement>,
        inputs: _ViewInputs,
    ) -> _ViewOutputs {
        let graph = inputs.graph
        let placementsReference = Forward<Attribute<ContainerLayout.Result>>()
        let built = MutableBox<(structure: AnyHashable, outputs: [_ViewOutputs])?>(value: nil)

        let children: Attribute<[_ViewOutputs]> = graph.rule(name: "container.children") {
            let value = content.wrappedValue
            let structure = ViewChildrenBuilder.structure(of: value)
            if let built = built.value, built.structure == structure { return built.outputs }

            let builder = ViewChildrenBuilder(graph: graph) { index in
                var child = inputs
                child.position = graph.rule(name: "child.position") {
                    let placements = placementsReference.value?.wrappedValue.placements ?? []
                    return index < placements.count ? placements[index].origin : inputs.position.wrappedValue
                }
                child.size = graph.rule(name: "child.size") {
                    let placements = placementsReference.value?.wrappedValue.placements ?? []
                    return index < placements.count ? placements[index].size : .zero
                }
                child.proposal = graph.rule(name: "child.proposal") {
                    let placements = placementsReference.value?.wrappedValue.placements ?? []
                    return index < placements.count ? placements[index].proposal : .unspecified
                }
                return child
            }
            builder.append(content.asGraphValue)
            built.value = (structure, builder.outputs)
            return builder.outputs
        }

        let computers: Attribute<[LayoutComputer]> = graph.rule(name: "container.computers") {
            children.wrappedValue.map { $0.layoutComputer?.wrappedValue ?? LayoutComputer() }
        }

        let layoutComputer: Attribute<LayoutComputer> = graph.rule(name: "container.layoutComputer") {
            let arrangement = arrangement.wrappedValue
            let computers = computers.wrappedValue
            return LayoutComputer { proposal in
                ContainerLayout.layout(arrangement, children: computers, proposal: proposal).size
            }
        }

        // The placements are in the container's own space plus its position: origins are in root coordinates.
        let placements: Attribute<ContainerLayout.Result> = graph.rule(name: "container.placements") {
            var result = ContainerLayout.layout(
                arrangement.wrappedValue, children: computers.wrappedValue,
                proposal: inputs.proposal.wrappedValue,
            )
            let origin = inputs.position.wrappedValue
            for index in result.placements.indices {
                let local = result.placements[index].origin
                result.placements[index].origin = Point3D(
                    x: origin.x + local.x, y: origin.y + local.y, z: origin.z + local.z,
                )
            }
            return result
        }
        placementsReference.value = placements

        let displayList: Attribute<DisplayList> = graph.rule(name: "container.displayList") {
            DisplayList(items: children.wrappedValue.flatMap { $0.displayList?.wrappedValue.items ?? [] })
        }

        let hitTestTree: Attribute<HitTestNode?> = graph.rule(name: "container.hitTest") {
            let nodes = children.wrappedValue.compactMap { $0.hitTestTree?.wrappedValue }
            if nodes.count <= 1 { return nodes.first }
            // A container has no region of its own: its children are tested, the last one on top.
            return HitTestNode(
                id: HitTestID(rawValue: Int(placements.index)), frame: inputs.bounds, shape: .none,
                children: nodes,
            )
        }

        return _ViewOutputs(
            layoutComputer: layoutComputer, preferences: PreferencesOutputs(), displayList: displayList,
            hitTestTree: hitTestTree,
        )
    }

    /// The outputs of a view that stands for several children (a `TupleView`, an `if`/`else`, an `AnyView`)
    /// when no stack surrounds it: a `VStack` with the default alignment and spacing.
    static func makeImplicitStack(_ content: _GraphValue<some View>, inputs: _ViewInputs)
        -> _ViewOutputs
    {
        let graph = inputs.graph
        return makeContainer(
            content: content.attribute(in: graph),
            arrangement: graph.input(name: "arrangement", ContainerArrangement.implicitStack),
            inputs: inputs,
        )
    }
}

extension Attribute {
    /// This attribute as a graph value.
    var asGraphValue: _GraphValue<V> { _GraphValue(attribute: self) }
}
