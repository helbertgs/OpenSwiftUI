//
// _EndedGesture.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 10, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

@MainActor
public struct _EndedGesture<Base: Gesture>: Gesture {
    public typealias Value = Base.Value
    public typealias Body = Never
    var base: Base
    var action: (Base.Value) -> Void

    public static func _makeGesture(gesture: _EndedGesture<Base>, inputs: _GestureInputs) -> _GestureOutputs<Base.Value> {
        let base = Base._makeGesture(gesture: gesture.base, inputs: inputs).node
        return _GestureOutputs(GestureNode(
            run: { event, store in
                let status = base.run(event, store)
                if case let .ended(value) = status { gesture.action(value) }
                return status
            },
            deadline: base.deadline,
            reset: base.reset,
        ))
    }
}
