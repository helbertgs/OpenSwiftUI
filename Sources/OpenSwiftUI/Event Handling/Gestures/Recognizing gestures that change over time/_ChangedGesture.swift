//
// _ChangedGesture.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A gesture that runs an action when the value of its base changes.
@MainActor
public struct _ChangedGesture<Base: Gesture>: Gesture where Base.Value: Equatable {
    public typealias Value = Base.Value
    public typealias Body = Never
    var base: Base
    var action: (Base.Value) -> Void

    public static func _makeGesture(gesture: _ChangedGesture<Base>, inputs: _GestureInputs) -> _GestureOutputs<Base.Value> {
        let base = Base._makeGesture(gesture: gesture.base, inputs: inputs).node
        let slot = inputs.slots.allocate()
        return _GestureOutputs(GestureNode(
            run: { event, store in
                let status = base.run(event, store)
                switch status {
                case let .pending(value), let .active(value):
                    if (store.values[slot] as? Base.Value) != value {
                        store.values[slot] = value
                        gesture.action(value)
                    }
                case .ended, .failed:
                    store.values[slot] = nil
                case .possible:
                    break
                }
                return status
            },
            deadline: base.deadline,
            reset: { store in
                store.values[slot] = nil
                base.reset(store)
            },
        ))
    }
}