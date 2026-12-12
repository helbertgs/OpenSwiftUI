// //
// // RotateGesture.swift
// // OpenSwiftUI
// //
// // Created by Helbert Gomes on Dec 10, 2026.
// // Licensed under the MIT License. See LICENSE in the project root for license information.
// // SPDX-License-Identifier: MIT

// import Foundation
// import OpenSpatial

// /// A gesture that recognizes a rotation motion and tracks the angle of the
// /// rotation.
// ///
// /// A rotate gesture tracks how a rotation event sequence changes. To
// /// recognize a rotate gesture on a view, create and configure the gesture,
// /// and then add it to the view using the ``View/gesture(_:including:)``
// /// modifier.
// ///
// /// Add a rotate gesture to a ``Rectangle`` and apply a rotation effect:
// ///
// ///     struct RotateGestureView: View {
// ///         @State private var angle = Angle(degrees: 0.0)
// ///
// ///         var rotation: some Gesture {
// ///             RotateGesture()
// ///                 .onChanged { value in
// ///                     angle = value.rotation
// ///                 }
// ///         }
// ///
// ///         var body: some View {
// ///             Rectangle()
// ///                 .frame(width: 200, height: 200, alignment: .center)
// ///                 .rotationEffect(angle)
// ///                 .gesture(rotation)
// ///         }
// ///     }
// @MainActor
// public struct RotateGesture : Gesture, Sendable {

//     /// The type representing the gesture's value.
//     public struct Value : Equatable, Sendable {

//         /// The time associated with the gesture's current event.
//         public var time: Date

//         /// The relative amount that the gesture has rotated by.
//         ///
//         /// A value of 30 degrees means that the user has interacted with the
//         /// gesture to rotate by 30 degrees relative to the amount before the
//         /// gesture.
//         public var rotation: Angle2D

//         /// The current rotation velocity.
//         public var velocity: Angle2D

//         /// The initial anchor point of the gesture in the modified view's
//         /// coordinate space.
//         public var startAnchor: UnitPoint

//         /// The initial center of the gesture in the modified view's coordinate
//         /// space.
//         public var startLocation: Point3D
//     }

//     /// The minimum delta required before the gesture succeeds.
//     public var minimumAngleDelta: Angle2D

//     public var inputKinds: GestureInputKinds

//     /// Creates a rotation gesture with a minimum delta for the gesture to
//     /// start, and the input kinds the gesture recognizes.
//     ///
//     /// - Parameters:
//     ///   - minimumAngleDelta: The minimum delta required before the gesture
//     ///     starts. The default value is a one-degree angle.
//     ///   - inputKinds: A set of input kinds that this gesture recognizes.
//     ///     If not specified, the gesture will recognize all applicable input
//     ///     kinds that a person can use to perform it.
//     public init(minimumAngleDelta: Angle2D = .degrees(1), inputKinds: GestureInputKinds = .all) {
//         self.minimumAngleDelta = minimumAngleDelta
//         self.inputKinds = inputKinds
//     }

//     /// The type of gesture representing the body of `Self`.
//     public typealias Body = Never

//     public static func _makeGesture(gesture _: RotateGesture, inputs _: _GestureInputs) -> _GestureOutputs<Never> {
//         _GestureOutputs(GestureNode(run: { _, _ in .possible }))
//     }
// }
