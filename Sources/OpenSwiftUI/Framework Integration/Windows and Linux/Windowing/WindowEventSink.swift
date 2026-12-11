//
// WindowEventSink.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

/// A change of window state reported by the window system (the *state* channel).
///
/// State is coalesced: the manager keeps the last value of each field and applies them in one pass.
package enum WindowStateEvent: Equatable, Sendable {
    case moved(x: Int, y: Int)
    /// The size in screen coordinates.
    case resized(width: Int, height: Int)
    /// The drawable size in pixels.
    case framebufferResized(width: Int, height: Int)
    case contentScaleChanged(Double)
    case focusChanged(Bool)
    case miniaturizedChanged(Bool)
    case maximizedChanged(Bool)
    case closeRequested
    case refreshRequested
}

/// An input event with its time in seconds (the *input* channel).
///
/// The window system reports locations in screen coordinates; the window converts them to points (``WindowState/screenCoordinatesPerPoint``)
/// before the event is queued, so what the graph receives is in points.
///
/// Input is an ordered queue and is never coalesced, except that only the last cursor movement is kept.
package enum InputEvent: Equatable, Sendable {
    package enum ButtonPhase: Equatable, Sendable {
        case pressed
        case released
    }

    case pointerMoved(location: Point3D, time: Double, modifiers: EventModifiers)
    case pointerButton(
        button: Int, phase: ButtonPhase, location: Point3D, time: Double, modifiers: EventModifiers,
    )
    case pointerEntered(Bool, location: Point3D, time: Double)
    case scroll(
        deltaX: Double, deltaY: Double, location: Point3D, time: Double, modifiers: EventModifiers,
    )
    case key(
        code: Int, scanCode: Int, phase: ButtonPhase, isRepeat: Bool, time: Double,
        modifiers: EventModifiers,
    )
    case text(String, time: Double)
    case drop(paths: [String], location: Point3D, time: Double)

    /// The event with its location divided by `factor`: screen coordinates to points.
    package func inPoints(screenCoordinatesPerPoint factor: Double) -> InputEvent {
        guard factor != 1, factor > 0 else { return self }
        func point(_ p: Point3D) -> Point3D { Point3D(x: p.x / factor, y: p.y / factor, z: p.z) }
        switch self {
        case let .pointerMoved(location, time, modifiers):
            return .pointerMoved(location: point(location), time: time, modifiers: modifiers)
        case let .pointerButton(button, phase, location, time, modifiers):
            return .pointerButton(
                button: button, phase: phase, location: point(location), time: time, modifiers: modifiers,
            )
        case let .pointerEntered(entered, location, time):
            return .pointerEntered(entered, location: point(location), time: time)
        case let .scroll(dx, dy, location, time, modifiers):
            return .scroll(
                deltaX: dx, deltaY: dy, location: point(location), time: time, modifiers: modifiers,
            )
        case let .drop(paths, location, time):
            return .drop(paths: paths, location: point(location), time: time)
        case .key, .text:
            return self
        }
    }
}

/// Receives what a window system reports about a window, on the main actor.
///
/// It has two channels with different rules: *state* is coalesced, *input* is an ordered queue.
@MainActor
package protocol WindowEventSink: AnyObject {
    /// The state channel.
    func window(_ window: WindowHandle, didChange event: WindowStateEvent)

    /// The input channel.
    func window(_ window: WindowHandle, didReceive event: InputEvent)
}
