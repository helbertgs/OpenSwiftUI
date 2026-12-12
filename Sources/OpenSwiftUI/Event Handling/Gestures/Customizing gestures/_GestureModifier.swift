//
// _GestureModifier.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@MainActor
public struct _GestureModifier<G: Gesture>: ViewModifier {
    public typealias Body = Never

    var gesture: G
    var priority: GestureEntry.Priority
    var mask: GestureMask

    public static func _makeView(
        modifier: _GraphValue<_GestureModifier<G>>, inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs,
    ) -> _ViewOutputs {
        .makeModifier(
            name: "Gesture", modifier: modifier, inputs: inputs, body: body,
            hitTest: { modifier, drawing, content in
                var node = HitTestNode.attaching(id: drawing.id, frame: drawing.bounds, content: content)
                let made = G._makeGesture(gesture: modifier.gesture, inputs: _GestureInputs()).node
                node.handlers.gestures.append(GestureEntry(
                    priority: modifier.priority, mask: modifier.mask,
                    run: { event, store in made.run(event, store).map { _ in () } },
                    deadline: made.deadline, reset: made.reset,
                ))
                return node
            },
        )
    }
}