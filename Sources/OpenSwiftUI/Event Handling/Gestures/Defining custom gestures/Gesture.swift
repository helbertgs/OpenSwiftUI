//
// Gesture.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 10, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// An instance that matches a sequence of events to a gesture, and returns a
/// stream of values for each of its states.
///
/// Create custom gestures by declaring types that conform to the `Gesture`
/// protocol.
@MainActor
public protocol Gesture<Value> {

    /// The type representing the gesture's value.
    associatedtype Value

    /// The type of gesture representing the body of `Self`.
    associatedtype Body : Gesture

    /// The content and behavior of the gesture.
    var body: Self.Body { get }

    static func _makeGesture(gesture: Self, inputs: _GestureInputs) -> _GestureOutputs<Self.Value>
}

public extension Gesture {
    static func _makeGesture(gesture: Self, inputs: _GestureInputs) -> _GestureOutputs<Self.Value> where Self.Body.Value == Self.Value {
        Body._makeGesture(gesture: gesture.body, inputs: inputs)
    }
}

extension Gesture {

    /// Sequences a gesture with another one to create a new gesture, which
    /// results in the second gesture only receiving events after the first
    /// gesture succeeds.
    ///
    /// - Parameter other: A gesture you want to combine with another gesture to
    ///   create a new, sequenced gesture.
    ///
    /// - Returns: A gesture that's a sequence of two gestures.
    public func sequenced<Other>(before other: Other) -> SequenceGesture<Self, Other> where Other : Gesture {
        SequenceGesture(self, other)
    }
}

extension Gesture {

    /// Combines a gesture with another gesture to create a new gesture that
    /// recognizes both gestures at the same time.
    ///
    /// - Parameter other: A gesture that you want to combine with your gesture
    ///   to create a new, combined gesture.
    ///
    /// - Returns: A gesture with two simultaneous gestures.
    public func simultaneously<Other>(with other: Other) -> SimultaneousGesture<Self, Other> where Other : Gesture {
        SimultaneousGesture(self, other)
    }
}

extension Gesture {

    /// Combines two gestures exclusively to create a new gesture where only one
    /// gesture succeeds, giving precedence to the first gesture.
    ///
    /// - Parameter other: A gesture you combine with your gesture, to create a
    ///   new, combined gesture.
    ///
    /// - Returns: A gesture that's the result of combining two gestures where
    ///   only one of them can succeed. SwiftUI gives precedence to the first
    ///   gesture.
    public func exclusively<Other>(before other: Other) -> ExclusiveGesture<Self, Other> where Other : Gesture {
        ExclusiveGesture(self, other)
    }
}

extension Gesture {

    /// Adds an action to perform when the gesture ends.
    ///
    /// - Important: The action is only performed if the gesture ends successfully.
    ///   Use a `@GestureState` property to track state that is reset
    ///   regardless of how the gesture ends.
    ///
    /// - Parameter action: The action to perform when this gesture ends. The
    ///   `action` closure's parameter contains the final value of the gesture.
    ///
    /// - Returns: A gesture that triggers `action` when the gesture ends.
    public func onEnded(_ action: @escaping (Value) -> Void) -> _EndedGesture<Self> {
        _EndedGesture(base: self, action: action)
    }
}

extension Gesture where Self.Value : Equatable {

    /// Adds an action to perform when the gesture's value changes.
    ///
    /// - Parameter action: The action to perform when this gesture's value
    ///   changes. The `action` closure's parameter contains the gesture's new
    ///   value.
    ///
    /// - Returns: A gesture that triggers `action` when this gesture's value
    ///   changes.
    public func onChanged(_ action: @escaping (Value) -> Void) -> _ChangedGesture<Self> where Value: Equatable {
        _ChangedGesture(base: self, action: action)
    }
}

extension Gesture {

    /// Returns a gesture that uses the given closure to map over this
    /// gesture's value.
    public func map<T>(_ body: @escaping (Self.Value) -> T) -> _MapGesture<Self, T> {
        fatalError("Not implemented yet")
    }
}

extension Gesture {

    /// Updates the provided gesture state property as the gesture's value
    /// changes.
    ///
    /// Use this callback to update transient UI state as described in
    /// <doc:Adding-Interactivity-with-Gestures>.
    ///
    /// - Parameters:
    ///   - state: A binding to a view's ``GestureState`` property.
    ///   - body: The callback that SwiftUI invokes as the gesture's value
    ///     changes. Its `currentState` parameter is the updated state of the
    ///     gesture. The `gestureState` parameter is the previous state of the
    ///     gesture, and the `transaction` is the context of the gesture.
    ///
    /// - Returns: A version of the gesture that updates the provided `state` as
    ///   the originating gesture's value changes and that resets the `state`
    ///   to its initial value when the user or the system ends or cancels the
    ///   gesture.
    public func updating<State>(_ state: GestureState<State>, body: @escaping (Self.Value, inout State, inout Transaction) -> Void) -> GestureStateGesture<Self, State> {
         GestureStateGesture(base: self, state: state, body: body)
    }
}

extension Gesture {

    /// Combines a gesture with keyboard modifiers.
    ///
    /// The gesture receives updates while the user presses the modifier keys
    /// that correspond to the given modifiers option set.
    ///
    /// - Parameter modifiers: A set of flags that correspond to the modifier
    ///   keys that the user needs to hold down.
    ///
    /// - Returns: A new gesture that combines a gesture with keyboard
    ///   modifiers.
    public func modifiers(_ modifiers: EventModifiers) -> _ModifiersGesture<Self> {
        fatalError("Not implemented yet")
    }
}

extension Never: Gesture {
    public typealias Value = Never
    public static func _makeGesture(gesture _: Never, inputs _: _GestureInputs) -> _GestureOutputs<Never> {
        fatalError()
    }
}


public extension Gesture where Body == Never {
    var body: Never { fatalError("\(Self.self) is a primitive gesture: it has no body") }
}
