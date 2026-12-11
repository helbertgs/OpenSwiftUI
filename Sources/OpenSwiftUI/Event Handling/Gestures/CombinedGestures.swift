//
// CombinedGestures.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

/// A gesture that needs its first gesture to end before its second one starts.
@MainActor
public struct SequenceGesture<First: Gesture, Second: Gesture>: Gesture {
    public typealias Body = Never

    public enum Value {
        case first(First.Value)
        case second(First.Value, Second.Value?)
    }

    public var first: First
    public var second: Second

    public init(_ first: First, _ second: Second) {
        self.first = first
        self.second = second
    }

    private struct State { var firstValue: First.Value? }

    public static func _makeGesture(gesture: SequenceGesture<First, Second>, inputs: _GestureInputs) -> _GestureOutputs<Value> {
        let a = First._makeGesture(gesture: gesture.first, inputs: inputs).node
        let b = Second._makeGesture(gesture: gesture.second, inputs: inputs).node
        let slot = inputs.slots.allocate()
        return _GestureOutputs(GestureNode(
            run: { event, store in
                guard let state = store.values[slot] as? State, let firstValue = state.firstValue else {
                    switch a.run(event, store) {
                    case let .ended(value):
                        store.values[slot] = State(firstValue: value)
                        return .pending(.second(value, nil))
                    case let .active(value), let .pending(value): return .pending(.first(value))
                    case .possible: return .possible
                    case .failed: return .failed
                    }
                }
                switch b.run(event, store) {
                case .possible: return .pending(.second(firstValue, nil))
                case let .pending(value): return .pending(.second(firstValue, value))
                case let .active(value): return .active(.second(firstValue, value))
                case let .ended(value): store.values[slot] = nil; return .ended(.second(firstValue, value))
                case .failed: store.values[slot] = nil; return .failed
                }
            },
            deadline: { store in
                (store.values[slot] as? State)?.firstValue == nil ? a.deadline(store) : b.deadline(store)
            },
            reset: { store in
                // What the first gesture yielded survives the reset a new press makes: it is what the second one waits for.
                a.reset(store)
                b.reset(store)
            },
        ))
    }
}

/// A gesture that receives the input of both its gestures at once.
@MainActor
public struct SimultaneousGesture<First: Gesture, Second: Gesture>: Gesture {
    public typealias Body = Never

    public struct Value {
        public var first: First.Value?
        public var second: Second.Value?
    }

    public var first: First
    public var second: Second

    public init(_ first: First, _ second: Second) {
        self.first = first
        self.second = second
    }

    public static func _makeGesture(gesture: SimultaneousGesture<First, Second>, inputs: _GestureInputs) -> _GestureOutputs<Value> {
        let a = First._makeGesture(gesture: gesture.first, inputs: inputs).node
        let b = Second._makeGesture(gesture: gesture.second, inputs: inputs).node
        let slot = inputs.slots.allocate() // which of the two ended or failed: bit 0 and bit 1
        return _GestureOutputs(GestureNode(
            run: { event, store in
                var done = store.values[slot] as? Int ?? 0
                var value = Value()
                var live = false, ended = false
                if done & 1 == 0 {
                    switch a.run(event, store) {
                    case let .active(v), let .pending(v): value.first = v; live = true
                    case let .ended(v): value.first = v; done |= 1; ended = true
                    case .failed: done |= 1
                    case .possible: live = live || false
                    }
                }
                if done & 2 == 0 {
                    switch b.run(event, store) {
                    case let .active(v), let .pending(v): value.second = v; live = true
                    case let .ended(v): value.second = v; done |= 2; ended = true
                    case .failed: done |= 2
                    case .possible: break
                    }
                }
                store.values[slot] = done == 3 ? nil : done
                if done == 3 { return ended ? .ended(value) : .failed }
                return live || ended ? .active(value) : .possible
            },
            deadline: { store in
                [a.deadline(store), b.deadline(store)].compactMap(\.self).min()
            },
            reset: { store in
                store.values[slot] = nil
                a.reset(store)
                b.reset(store)
            },
        ))
    }
}

/// A gesture that recognizes only one of its two gestures: the first to be recognized, the first one if both are.
@MainActor
public struct ExclusiveGesture<First: Gesture, Second: Gesture>: Gesture {
    public typealias Body = Never

    public enum Value {
        case first(First.Value)
        case second(Second.Value)
    }

    public var first: First
    public var second: Second

    public init(_ first: First, _ second: Second) {
        self.first = first
        self.second = second
    }

    public static func _makeGesture(gesture: ExclusiveGesture<First, Second>, inputs: _GestureInputs) -> _GestureOutputs<Value> {
        let a = First._makeGesture(gesture: gesture.first, inputs: inputs).node
        let b = Second._makeGesture(gesture: gesture.second, inputs: inputs).node
        let slot = inputs.slots.allocate() // 1: the first won, 2: the second won, 4: the first failed, 8: the second failed
        return _GestureOutputs(GestureNode(
            run: { event, store in
                var flags = store.values[slot] as? Int ?? 0
                defer { store.values[slot] = flags }
                if flags & 2 == 0, flags & 4 == 0 {
                    let status = a.run(event, store)
                    switch status {
                    case let .active(v): flags |= 1; b.reset(store); return .active(.first(v))
                    case let .ended(v): flags = 0; b.reset(store); return .ended(.first(v))
                    case let .pending(v): return .pending(.first(v))
                    case .failed: flags |= 4
                    case .possible: break
                    }
                }
                if flags & 1 == 0, flags & 8 == 0 {
                    switch b.run(event, store) {
                    case let .active(v): flags |= 2; a.reset(store); return .active(.second(v))
                    case let .ended(v): flags = 0; a.reset(store); return .ended(.second(v))
                    case let .pending(v): return .pending(.second(v))
                    case .failed: flags |= 8
                    case .possible: break
                    }
                }
                if flags & 12 == 12 { flags = 0; return .failed }
                return .possible
            },
            deadline: { store in
                [a.deadline(store), b.deadline(store)].compactMap(\.self).min()
            },
            reset: { store in
                store.values[slot] = nil
                a.reset(store)
                b.reset(store)
            },
        ))
    }
}

public extension Gesture {
    /// A gesture that needs this one to end and then `other`.
    func sequenced<Other: Gesture>(before other: Other) -> SequenceGesture<Self, Other> {
        SequenceGesture(self, other)
    }

    /// A gesture that receives the input together with `other`.
    func simultaneously<Other: Gesture>(with other: Other) -> SimultaneousGesture<Self, Other> {
        SimultaneousGesture(self, other)
    }

    /// A gesture that recognizes this one or `other`, this one first.
    func exclusively<Other: Gesture>(before other: Other) -> ExclusiveGesture<Self, Other> {
        ExclusiveGesture(self, other)
    }
}

extension SequenceGesture.Value: Equatable where First.Value: Equatable, Second.Value: Equatable {}
extension SimultaneousGesture.Value: Equatable where First.Value: Equatable, Second.Value: Equatable {}
extension ExclusiveGesture.Value: Equatable where First.Value: Equatable, Second.Value: Equatable {}
