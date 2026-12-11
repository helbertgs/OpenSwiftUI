//
// View+Gestures.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

/// A gesture attached to a view, as the router sees it (ADR 0003, section 3.4).
struct GestureEntry {
    enum Priority {
        /// Deeper views first: the first gesture that becomes active wins.
        case normal
        /// Before the gestures of the subviews.
        case high
        /// Does not compete: it runs along with the others.
        case simultaneous
    }

    var priority: Priority
    var mask: GestureMask
    var run: (GestureEvent, GestureStore) -> GestureStatus<Void>
    var deadline: (GestureStore) -> Double?
    var reset: (GestureStore) -> Void
}

/// Attaches a gesture to the view.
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

public extension View {
    /// Attaches `gesture` to the view. The gestures of the subviews take precedence over it.
    func gesture<G: Gesture>(_ gesture: G, including mask: GestureMask = .all) -> some View {
        modifier(_GestureModifier(gesture: gesture, priority: .normal, mask: mask))
    }

    /// Attaches `gesture` to the view with precedence over the gestures of the subviews.
    func highPriorityGesture<G: Gesture>(_ gesture: G, including mask: GestureMask = .all) -> some View {
        modifier(_GestureModifier(gesture: gesture, priority: .high, mask: mask))
    }

    /// Attaches `gesture` to the view so that it runs along with the gestures of the subviews.
    func simultaneousGesture<G: Gesture>(_ gesture: G, including mask: GestureMask = .all) -> some View {
        modifier(_GestureModifier(gesture: gesture, priority: .simultaneous, mask: mask))
    }

    /// Runs `action` when the view is pressed for `minimumDuration` seconds.
    func onLongPressGesture(
        minimumDuration: Double = 0.5, maximumDistance: Double = 10,
        perform action: @escaping @MainActor () -> Void,
        onPressingChanged: (@MainActor (Bool) -> Void)? = nil,
    ) -> some View {
        gesture(
            LongPressGesture(minimumDuration: minimumDuration, maximumDistance: maximumDistance)
                .onChanged { onPressingChanged?($0) }
                .onEnded { _ in
                    onPressingChanged?(false)
                    action()
                },
        )
    }
}
