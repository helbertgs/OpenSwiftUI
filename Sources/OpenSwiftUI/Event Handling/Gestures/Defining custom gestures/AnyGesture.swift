// //
// // AnyGesture.swift
// // OpenSwiftUI
// //
// // Created by Helbert Gomes on Dec 10, 2026.
// // Licensed under the MIT License. See LICENSE in the project root for license information.
// // SPDX-License-Identifier: MIT

// import Foundation

// /// A type-erased gesture.
// public struct AnyGesture<Value> : Gesture, ~Sendable {

//     /// Creates an instance from another gesture.
//     ///
//     /// - Parameter gesture: A gesture that you use to create a new gesture.
//     public init<T>(_ gesture: T) where Value == T.Value, T : Gesture {
//     }

//     /// The type of gesture representing the body of `Self`.
//     public typealias Body = Never
// }
