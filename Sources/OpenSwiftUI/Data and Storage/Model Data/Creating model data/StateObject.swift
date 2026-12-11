//
// StateObject.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenCombine

/// A property wrapper type that instantiates an observable object once per node.
///
/// The object is created when the node is built, not every time the view struct is created, so it
/// outlives the struct. The view updates when the object announces a change.
@MainActor
@propertyWrapper
public struct StateObject<ObjectType: OpenCombine.ObservableObject>: DynamicProperty {
    private nonisolated(unsafe) let thunk: () -> ObjectType
    fileprivate nonisolated(unsafe) var _object: ObjectType?

    /// Creates a state object with an initial wrapped value.
    ///
    /// The autoclosure runs once, when the node is built.
    public nonisolated init(wrappedValue thunk: @autoclosure @escaping () -> ObjectType) {
        self.thunk = thunk
    }

    /// The underlying value referenced by the state object.
    public var wrappedValue: ObjectType {
        guard let object = _object else {
            fatalError("StateObject<\(ObjectType.self)> was read before it was installed in a view")
        }
        return object
    }

    /// A projection that creates bindings to the properties of the object.
    public var projectedValue: ObservedObject<ObjectType>.Wrapper {
        .init(value: wrappedValue)
    }

    public static func _makeProperty(
        in buffer: inout _DynamicPropertyBuffer, container: _GraphValue<some Any>, fieldOffset: Int,
        inputs: inout _GraphInputs,
    ) {
        let field = withUnsafeBytes(of: container.wrappedValue) { bytes in
            (bytes.baseAddress! + fieldOffset).assumingMemoryBound(to: StateObject<ObjectType>.self)
                .pointee
        }
        let object = field.thunk()
        let observation = ObjectObservation(graph: inputs.environment.graph)
        observation.observe(object)
        buffer.append(
            StateObjectBox(object: object, observation: observation), fieldOffset: fieldOffset,
        )
    }
}

@MainActor
private struct StateObjectBox<ObjectType: OpenCombine.ObservableObject>: DynamicPropertyBox {
    let object: ObjectType
    let observation: ObjectObservation

    func update(property: inout StateObject<ObjectType>, phase _: _GraphInputs.Phase) -> Bool {
        property._object = object
        observation.track()
        return false
    }

    func destroy() { observation.destroy() }
}
