//
// _DynamicPropertyBuffer.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Jun 22, 2022.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Swift

/// The state box behind one dynamic property (`@State`, `@Environment`, …) of a view.
///
/// A box lives in the node's ``_DynamicPropertyBuffer``. Before each evaluation of `body`,
/// ``update(property:phase:)`` rewrites the property stored in the view's copy.
@MainActor
protocol DynamicPropertyBox {
    /// The property type this box serves.
    associatedtype Property

    /// Rewrites `property` in place. Returns `true` when the property's value changed.
    func update(property: inout Property, phase: _GraphInputs.Phase) -> Bool

    /// Releases what the box holds (subscriptions, cancellables).
    func destroy()
}

extension DynamicPropertyBox {
    func destroy() {}
}

/// Type-erased access to a ``DynamicPropertyBox`` through the address of its field.
@MainActor
private struct AnyDynamicPropertyBox {
    let update: (UnsafeMutableRawPointer, _GraphInputs.Phase) -> Bool
    let destroy: () -> Void

    init<B: DynamicPropertyBox>(_ box: B) {
        update = { pointer, phase in
            box.update(property: &pointer.assumingMemoryBound(to: B.Property.self).pointee, phase: phase)
        }
        destroy = box.destroy
    }
}

/// The dynamic properties of one node: a list of `(offset, box)`.
public struct _DynamicPropertyBuffer {
    @MainActor private struct Item {
        let offset: Int
        let box: AnyDynamicPropertyBox
    }

    private var items: [Item] = []

    /// Creates an empty buffer.
    public init() {}

    /// The number of registered properties.
    var count: Int { items.count }

    /// The offsets of the registered properties, in registration order.
    var offsets: [Int] { items.map(\.offset) }

    /// Registers `box` for the field at `fieldOffset` of the container.
    @MainActor mutating func append(_ box: some DynamicPropertyBox, fieldOffset: Int) {
        items.append(Item(offset: fieldOffset, box: AnyDynamicPropertyBox(box)))
    }

    /// Updates every property stored in `container`, which is the node's copy of the view.
    ///
    /// - Returns: `true` when any box reported a change.
    @discardableResult
    @MainActor func update(container: inout some Any, phase: _GraphInputs.Phase) -> Bool {
        guard !items.isEmpty else { return false }
        return withUnsafeMutableBytes(of: &container) { bytes in
            var changed = false
            for item in items {
                if item.box.update(bytes.baseAddress! + item.offset, phase) { changed = true }
            }
            return changed
        }
    }

    /// Releases every box. Call it when the node's `Subgraph` is invalidated.
    @MainActor func destroy() {
        for item in items { item.box.destroy() }
    }

    /// Registers the dynamic-property fields of `type`, which sits at `baseOffset` in the container.
    @MainActor mutating func addProperties(
        of type: Any.Type, container: _GraphValue<some Any>, baseOffset: Int, inputs: inout _GraphInputs,
    ) {
        for field in FieldReflection.fields(of: type) {
            guard let propertyType = field.type as? any DynamicProperty.Type else { continue }
            func make<P: DynamicProperty>(_: P.Type) {
                P._makeProperty(
                    in: &self, container: container, fieldOffset: baseOffset + field.offset, inputs: &inputs,
                )
            }
            make(propertyType)
        }
    }

    /// Builds the buffer for the view type `V`.
    @MainActor static func make<V>(
        for type: V.Type, container: _GraphValue<V>, inputs: inout _GraphInputs,
    ) -> _DynamicPropertyBuffer {
        var buffer = _DynamicPropertyBuffer()
        buffer.addProperties(of: type, container: container, baseOffset: 0, inputs: &inputs)
        return buffer
    }
}
