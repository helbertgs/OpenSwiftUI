//
// FocusState.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

/// A property wrapper that tells which view has the keyboard focus of the window.
///
/// `FocusState<Bool>` says whether one view has it; `FocusState<Field?>` says which of several does.
@propertyWrapper
@MainActor
public struct FocusState<Value: Hashable>: DynamicProperty {
    private nonisolated(unsafe) let _initial: Value
    fileprivate nonisolated(unsafe) var _box: FocusStateBox<Value>?

    public nonisolated init(wrappedValue: Value) {
        _initial = wrappedValue
    }

    public nonisolated init() where Value == Bool {
        _initial = false
    }

    public nonisolated init<T: Hashable>() where Value == T? {
        _initial = nil
    }

    /// The focused value: `true` or the value of the focused view, or what the state started as when nothing has focus.
    public var wrappedValue: Value {
        get { _box?.attribute.wrappedValue ?? _initial }
        nonmutating set {
            guard let box = _box else { return }
            box.attribute.graph.perform(Transaction()) { box.attribute.wrappedValue = newValue }
        }
    }

    /// A binding to pass to ``View/focused(_:equals:)``.
    public var projectedValue: FocusState<Value>.Binding { Binding(state: self) }

    /// A binding to a ``FocusState``.
    @MainActor
    @propertyWrapper
    public struct Binding {
        let state: FocusState<Value>

        public var wrappedValue: Value {
            get { state.wrappedValue }
            nonmutating set { state.wrappedValue = newValue }
        }

        public var projectedValue: FocusState<Value>.Binding { self }
    }

    public static func _makeProperty(in buffer: inout _DynamicPropertyBuffer, container: _GraphValue<some Any>, fieldOffset: Int, inputs: inout _GraphInputs) {
        let state = withUnsafeBytes(of: container.wrappedValue) { bytes in
            (bytes.baseAddress! + fieldOffset).assumingMemoryBound(to: FocusState<Value>.self).pointee
        }
        let attribute = inputs.environment.graph.input(name: "focusState \(Value.self)", state._initial)
        buffer.append(FocusStateBox<Value>.Handle(box: FocusStateBox(attribute: attribute)), fieldOffset: fieldOffset)
    }
}

@MainActor
final class FocusStateBox<Value: Hashable> {
    let attribute: Attribute<Value>

    init(attribute: Attribute<Value>) {
        self.attribute = attribute
    }

    struct Handle: DynamicPropertyBox {
        let box: FocusStateBox<Value>

        func update(property: inout FocusState<Value>, phase _: _GraphInputs.Phase) -> Bool {
            property._box = box
            return false
        }
    }
}

/// What a focus target reads and writes of a ``FocusState``.
struct FocusBinding {
    var get: @MainActor () -> Bool
    var set: @MainActor (Bool) -> Void
}

/// Marks the view as one the keyboard focus can go to, or binds a ``FocusState`` to it.
@MainActor
public struct _FocusModifier: ViewModifier {
    public typealias Body = Never

    var isFocusable: Bool
    var binding: FocusBinding?

    public static func _makeView(
        modifier: _GraphValue<_FocusModifier>, inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs,
    ) -> _ViewOutputs {
        .makeModifier(
            name: "Focus", modifier: modifier, inputs: inputs, body: body,
            hitTest: { modifier, drawing, content in
                // A binding goes to the focus target right under it, so `focusable().focused(...)` is one stop, not two.
                if modifier.binding != nil, var inner = content, inner.handlers.focus != nil {
                    inner.handlers.focus?.binding = modifier.binding
                    return inner
                }
                var node = HitTestNode.attaching(id: drawing.id, frame: drawing.bounds, content: content)
                if modifier.isFocusable { node.handlers.focus = FocusTarget(binding: modifier.binding) }
                return node
            },
        )
    }
}

public extension View {
    /// Whether the view can have the keyboard focus.
    func focusable(_ isFocusable: Bool = true) -> some View {
        modifier(_FocusModifier(isFocusable: isFocusable, binding: nil))
    }

    /// Binds `binding` to the focus of the view: `true` while it has focus, and setting it moves the focus.
    func focused(_ binding: FocusState<Bool>.Binding) -> some View {
        modifier(_FocusModifier(
            isFocusable: true, binding: FocusBinding(get: { binding.wrappedValue }, set: { binding.wrappedValue = $0 }),
        ))
    }

    /// Binds `binding` to the focus of the view: it is `value` while the view has focus.
    func focused<V: Hashable>(_ binding: FocusState<V?>.Binding, equals value: V) -> some View {
        modifier(_FocusModifier(
            isFocusable: true,
            binding: FocusBinding(
                get: { binding.wrappedValue == value },
                set: { isFocused in
                    if isFocused { binding.wrappedValue = value } else if binding.wrappedValue == value { binding.wrappedValue = nil }
                },
            ),
        ))
    }
}
