//
// DragGesture.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 10, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import OpenSpatial

/// A dragging motion that invokes an action as the drag-event sequence changes.
///
/// To recognize a drag gesture on a view, create and configure the gesture, and
/// then add it to the view using the ``View/gesture(_:including:)`` modifier.
///
/// Add a drag gesture to a ``Circle`` and change its color while the user
/// performs the drag gesture:
///
///     struct DragGestureView: View {
///         @State private var isDragging = false
///
///         var drag: some Gesture {
///             DragGesture()
///                 .onChanged { _ in self.isDragging = true }
///                 .onEnded { _ in self.isDragging = false }
///         }
///
///         var body: some View {
///             Circle()
///                 .fill(self.isDragging ? Color.red : Color.blue)
///                 .frame(width: 100, height: 100, alignment: .center)
///                 .gesture(drag)
///         }
///     }
public struct DragGesture : Gesture, Sendable {

    /// The attributes of a drag gesture.
    public struct Value : Equatable, Sendable {

        /// The time associated with the drag gesture's current event.
        public var time: Date

        /// The location of the drag gesture's current event.
        public var location: Point3D

        /// The location of the drag gesture's first event.
        public var startLocation: Point3D

        /// The total translation from the start of the drag gesture to the
        /// current event of the drag gesture.
        ///
        /// This is equivalent to `location.{x,y} - startLocation.{x,y}`.
        public var translation: Size3D {
            .init(
                width: location.x - startLocation.x,
                height: location.y - startLocation.y
            )
        }

        /// The current drag velocity.
        public var velocity: Size3D { .zero }

        /// A prediction, based on the current drag velocity, of where the final
        /// location will be if dragging stopped now.
        public var predictedEndLocation: Point3D { .zero }

        /// A prediction, based on the current drag velocity, of what the final
        /// translation will be if dragging stopped now.
        public var predictedEndTranslation: Size3D { .zero }
    }

    /// The minimum dragging distance before the gesture succeeds.
    public var minimumDistance: Double

    /// The coordinate space in which to receive location values.
    public var coordinateSpace: CoordinateSpace

    /// A set of input kinds that this gesture recognizes.
    public var inputKinds: GestureInputKinds

    /// Creates a dragging gesture with the minimum dragging distance before the
    /// gesture succeeds, the coordinate space of the gesture's location, and
    /// the input kinds the gesture recognizes.
    ///
    /// - Parameters:
    ///   - minimumDistance: The minimum distance a person needs to drag
    ///     before the drag gesture begins.
    ///   - coordinateSpace: The coordinate space of the dragging gesture's
    ///     location.
    ///   - inputKinds: A set of input kinds that this gesture recognizes.
    ///     If not specified, the gesture will recognize all applicable input
    ///     kinds that a person can use to perform it.
    public init(minimumDistance: Double = 10, coordinateSpace: CoordinateSpace = .local, inputKinds: GestureInputKinds = .all) {
        self.minimumDistance = minimumDistance
        self.coordinateSpace = coordinateSpace
        self.inputKinds = inputKinds
    }

    public typealias Body = Never
}
