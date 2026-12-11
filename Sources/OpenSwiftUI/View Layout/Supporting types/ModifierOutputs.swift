//
// ModifierOutputs.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

/// Where a modifier puts its content, relative to the modifier's own origin.
struct ModifierPlacement: Equatable {
    var origin: Point3D
    var size: Size3D
    /// The proposal the modifier made to its content.
    var proposal: ProposedViewSize
}

/// How a modifier measures and places its content (the same propose, size, place model as the containers).
struct ModifierLayout {
    /// The size of the modified view for a proposal, given the content's layout.
    var sizeThatFits: (_ proposal: ProposedViewSize, _ content: LayoutComputer) -> Size3D

    /// Where the content goes inside a modifier that was given `size` after being proposed `proposal`.
    var place:
        (_ size: Size3D, _ proposal: ProposedViewSize, _ content: LayoutComputer) -> ModifierPlacement

    /// The modifier does not change the layout: it is as big as its content, which gets the same proposal.
    static var passthrough: ModifierLayout {
        ModifierLayout(
            sizeThatFits: { proposal, content in content.sizeThatFits(proposal) },
            place: { _, proposal, content in
                ModifierPlacement(origin: .zero, size: content.sizeThatFits(proposal), proposal: proposal)
            },
        )
    }
}

/// What a modifier knows when it draws.
struct ModifierDrawing {
    /// The identity of the modifier as a hit-test target.
    var id = HitTestID(rawValue: 0)
    /// The bounds of the modified view, in root coordinates.
    var bounds: Rect3D
    var environment: EnvironmentValues
}

extension DisplayList {
    /// `list` wrapped in one effect item, or `list` itself when it is empty (there is nothing to affect).
    ///
    /// The item's frame is `frame` applied to the frame of the content.
    static func wrapping(
        _ list: DisplayList, in effect: DisplayList.Effect, frame: (Rect3D) -> Rect3D = { $0 },
    ) -> DisplayList {
        guard !list.items.isEmpty else { return list }
        let content = GraphicsContext.frame(of: list)
        return DisplayList(items: [
            DisplayList.Item(frame: frame(content), value: .effect(effect, list)),
        ])
    }

    /// `list` under a transform. The content is in root coordinates, so `transform` is applied to them directly.
    static func transforming(_ list: DisplayList, by transform: AffineTransform3D) -> DisplayList {
        wrapping(list, in: .transform(transform), frame: { transform.apply(to: $0) })
    }
}

@MainActor
extension _ViewOutputs {
    /// Builds the outputs of a modifier that has one content view.
    ///
    /// ```
    /// modifier + inputs.size + inputs.proposal + content layout ──> placement
    /// placement ──> content.position, content.size, content.proposal   (the content's inputs)
    /// modifier + content layout ──> layoutComputer
    /// modifier + content displayList + bounds ──> displayList
    /// ```
    ///
    /// - Parameters:
    ///   - modifier: The modifier.
    ///   - layout: How the modifier measures and places its content.
    ///   - draw: What the modifier draws, given the content's list. It may add items below and above it.
    static func makeModifier<Modifier>(
        name: String,
        modifier: _GraphValue<Modifier>,
        inputs: _ViewInputs,
        body: (_Graph, _ViewInputs) -> _ViewOutputs,
        layout: @escaping (Modifier) -> ModifierLayout = { _ in .passthrough },
        draw: @escaping (Modifier, ModifierDrawing, DisplayList) -> DisplayList = { _, _, list in list
        },
        hitTest: ((Modifier, ModifierDrawing, HitTestNode?) -> HitTestNode?)? = nil,
    ) -> _ViewOutputs {
        let graph = inputs.graph
        let modifierAttribute = modifier.attribute(in: graph)
        let contentComputer = Forward<Attribute<LayoutComputer>>()

        let spec = graph.rule(name: "\(name).layout") { layout(modifierAttribute.wrappedValue) }
        let placement: Attribute<ModifierPlacement> = graph.rule(name: "\(name).placement") {
            let content = contentComputer.value?.wrappedValue ?? LayoutComputer()
            var placement = spec.wrappedValue.place(
                inputs.size.wrappedValue, inputs.proposal.wrappedValue, content,
            )
            let origin = inputs.position.wrappedValue
            placement.origin = Point3D(
                x: origin.x + placement.origin.x, y: origin.y + placement.origin.y,
                z: origin.z + placement.origin.z,
            )
            return placement
        }

        var contentInputs = inputs
        contentInputs.position = graph.rule(name: "\(name).content.position") {
            placement.wrappedValue.origin
        }
        contentInputs.size = graph.rule(name: "\(name).content.size") { placement.wrappedValue.size }
        contentInputs.proposal = graph.rule(name: "\(name).content.proposal") {
            placement.wrappedValue.proposal
        }
        let content = body(_Graph(graph), contentInputs)
        contentComputer.value = content.layoutComputer

        let layoutComputer: Attribute<LayoutComputer> = graph.rule(name: "\(name).layoutComputer") {
            let spec = spec.wrappedValue
            let content = content.layoutComputer?.wrappedValue ?? LayoutComputer()
            return LayoutComputer { spec.sizeThatFits($0, content) }
        }
        let displayList: Attribute<DisplayList> = graph.rule(name: "\(name).displayList") {
            let drawing = ModifierDrawing(
                bounds: inputs.bounds, environment: inputs.environment.wrappedValue,
            )
            return draw(
                modifierAttribute.wrappedValue, drawing, content.displayList?.wrappedValue ?? DisplayList(),
            )
        }
        var hitTestTree = content.hitTestTree
        if let hitTest {
            hitTestTree = graph.rule(name: "\(name).hitTest") {
                let drawing = ModifierDrawing(
                    id: HitTestID(rawValue: Int(modifierAttribute.index)), bounds: inputs.bounds,
                    environment: inputs.environment.wrappedValue,
                )
                return hitTest(modifierAttribute.wrappedValue, drawing, content.hitTestTree?.wrappedValue)
            }
        }
        return _ViewOutputs(
            layoutComputer: layoutComputer, preferences: content.preferences, displayList: displayList,
            hitTestTree: hitTestTree,
        )
    }

    /// Builds a secondary view (a background, an overlay or a mask) laid out in the bounds of the modified view.
    ///
    /// The secondary view is proposed the size of the modified view and placed by `alignment` inside it.
    static func makeSecondary<Secondary: View>(
        name: String,
        view: Attribute<Secondary>,
        alignment: Attribute<Alignment>,
        inputs: _ViewInputs,
    ) -> _ViewOutputs {
        let graph = inputs.graph
        let computer = Forward<Attribute<LayoutComputer>>()
        let placement: Attribute<ModifierPlacement> = graph.rule(name: "\(name).placement") {
            let size = inputs.size.wrappedValue
            let proposal = ProposedViewSize(size)
            let own = (computer.value?.wrappedValue ?? LayoutComputer()).sizeThatFits(proposal)
            let alignment = alignment.wrappedValue
            let origin = inputs.position.wrappedValue
            return ModifierPlacement(
                origin: Point3D(
                    x: origin.x + (size.width - own.width) * alignment.horizontal.fraction,
                    y: origin.y + (size.height - own.height) * alignment.vertical.fraction,
                    z: origin.z,
                ),
                size: own,
                proposal: proposal,
            )
        }
        var secondary = inputs
        secondary.position = graph.rule(name: "\(name).position") { placement.wrappedValue.origin }
        secondary.size = graph.rule(name: "\(name).size") { placement.wrappedValue.size }
        secondary.proposal = graph.rule(name: "\(name).proposal") { placement.wrappedValue.proposal }
        let outputs = Secondary._makeView(view: view.asGraphValue, inputs: secondary)
        computer.value = outputs.layoutComputer
        return outputs
    }
}
