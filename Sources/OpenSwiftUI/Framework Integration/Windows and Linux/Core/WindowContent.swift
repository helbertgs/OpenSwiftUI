//
// WindowContent.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

/// What a ``_Window`` shows: it gives the content its frame, tells it when it moved into the window, and asks it to draw.
///
/// This is all the window needs from its content; there is no view hierarchy and no responder chain.
/// Content whose graph can ask the loop to wake it up at a time, without any event: an animation in progress.
@MainActor
protocol DeadlineHost: AnyObject {
    /// Seconds until the graph wants to run again: `0` when it is due, `nil` when it waits for nothing.
    var secondsUntilNextUpdate: Double? { get }

    /// Called when the loop woke up: asks for a frame if a deadline is due.
    func deadlineReached()
}

@MainActor
protocol WindowContent: AnyObject {
    /// The frame of the content in its window.
    var frame: Rect3D { get set }

    /// How many screen coordinates one point covers. The content lays out in points: it proposes `frame.size ÷ screenCoordinatesPerPoint`.
    var screenCoordinatesPerPoint: Double { get set }

    /// The window the content is in.
    var window: _Window? { get set }

    /// Whether the content needs a frame.
    var needsDisplay: Bool { get set }

    /// Called when the content was put into ``window``.
    func viewDidMoveToWindow()

    /// Draws a frame when the content needs one.
    func display()
}
