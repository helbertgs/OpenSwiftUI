//
// GestureEvent.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// One input sample for a gesture, in the coordinates of the view the gesture is attached to.
struct GestureEvent {

    /// The kind of input event.
    var kind: Kind
    
    /// In points, relative to the origin of the view's frame.
    var location: Point3D
    
    /// The time of the input event, in seconds. Only differences between events mean anything.
    var time: Double
    
    /// The time on the router's clock when the event was handled: what deadlines are measured against.
    var now: Double
    
    /// Whether the location is in the region of the view.
    var isInside: Bool
}

extension GestureEvent {

    /// The kind of input event.
    enum Kind { case down, move, up, cancel, tick }
}