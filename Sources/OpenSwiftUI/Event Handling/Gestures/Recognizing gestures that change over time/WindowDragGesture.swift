// //
// // DragGesture.swift
// // OpenSwiftUI
// //
// // Created by Helbert Gomes on Dec 10, 2026.
// // Licensed under the MIT License. See LICENSE in the project root for license information.
// // SPDX-License-Identifier: MIT

// import Foundation
// import OpenSpatial

// /// A gesture that recognizes the motion of and handles dragging a window.
// ///
// /// To recognize a window drag gesture on a view, create and configure the
// /// gesture, and then add it to the view using the ``View/gesture(_:isEnabled:)``
// /// modifier. Consider also letting the gesture [handle events that activate the
// /// containing window](doc://com.apple.documentation/documentation/SwiftUI/View/allowsWindowActivationEvents(_:))
// /// so that dragging the containing window works even when it’s inactive.
// ///
// /// To add a window drag gesture to a ``Circle`` and change its color while a
// /// user performs the window drag gesture:
// ///
// /// ```
// /// struct MyView: View {
// ///     @GestureState var isDraggingWindow = false
// ///
// ///     var dragWindow: some Gesture {
// ///         WindowDragGesture()
// ///             .updating($isDraggingWindow) { _, state, _ in
// ///                 state = true
// ///             }
// ///     }
// ///
// ///     var body: some View {
// ///         Circle()
// ///             .fill(isDraggingWindow ? Color.green : .blue)
// ///             .frame(width: 50, height: 50)
// ///             .gesture(dragWindow)
// ///             .allowsWindowActivationEvents()
// ///     }
// /// }
// /// ```
// public struct WindowDragGesture : Gesture, Sendable {

//     /// The properties of a window drag gesture.
//     public struct Value : Equatable, Sendable { }

//     /// Creates a window drag gesture.
//     public init() {
//     }

//     public typealias Body = Never
// }
