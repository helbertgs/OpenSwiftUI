//
// TapGesture.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 10, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A gesture that recognizes one or more taps.
///
/// To recognize a tap gesture on a view, create and configure the gesture, and
/// then add it to the view using the ``View/gesture(_:including:)`` modifier.
/// The following code adds a tap gesture to a ``Circle`` that toggles the color
/// of the circle:
///
///     struct TapGestureView: View {
///         @State private var tapped = false
///
///         var tap: some Gesture {
///             TapGesture(count: 1)
///                 .onEnded { _ in self.tapped = !self.tapped }
///         }
///
///         var body: some View {
///             Circle()
///                 .fill(self.tapped ? Color.blue : Color.red)
///                 .frame(width: 100, height: 100, alignment: .center)
///                 .gesture(tap)
///         }
///     }
public struct TapGesture : Gesture, Sendable {

    /// The required number of tap events.
    public var count: Int

    /// A set of input kinds that this gesture recognizes.
    public var inputKinds: GestureInputKinds

    /// Creates a tap gesture with the number of required taps.
    ///
    /// - Parameter count: The required number of taps to complete the tap
    ///   gesture.
    public init(count: Int = 1) {
        self.count = count
        self.inputKinds = .all
    }

    /// The type of gesture representing the body of `Self`.
    public typealias Body = Never

    /// The type representing the gesture's value.
    public typealias Value = Void
}

extension TapGesture {

    /// Creates a tap gesture with the number of required taps and the
    /// input kinds the gesture recognizes.
    ///
    /// - Parameters:
    ///   - count: The required number of taps to complete the tap
    ///     gesture.
    ///   - inputKinds: A set of input kinds that this gesture recognizes.
    ///     If not specified, the gesture will recognize all applicable input
    ///     kinds that a person can use to perform it.
    public init(count: Int = 1, inputKinds: GestureInputKinds = .all) {
        self.count = count
        self.inputKinds = inputKinds
    }
}
