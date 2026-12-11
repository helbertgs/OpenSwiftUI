//
// KeyPress.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

/// A key event, as `onKeyPress` handlers see it.
public struct KeyPress {
    /// The phases of a key press.
    public struct Phases: OptionSet, Sendable {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }

        /// The key went down.
        public static let down = Phases(rawValue: 1 << 0)
        /// The key is held down and repeats.
        public static let `repeat` = Phases(rawValue: 1 << 1)
        /// The key came up.
        public static let up = Phases(rawValue: 1 << 2)
        public static let all: Phases = [.down, .repeat, .up]
    }

    /// What a handler did with the event.
    public enum Result: Sendable {
        /// The handler used the event: nothing else sees it.
        case handled
        /// The event goes on to the next handler.
        case ignored
    }

    public let phase: Phases
    public let key: KeyEquivalent
    /// The characters the key makes, with the modifiers applied (`shift` makes capitals).
    public let characters: String
    public let modifiers: EventModifiers

    init(phase: Phases, key: KeyEquivalent, characters: String, modifiers: EventModifiers) {
        self.phase = phase
        self.key = key
        self.characters = characters
        self.modifiers = modifiers
    }
}

extension KeyEquivalent {
    /// The key equivalent of a GLFW key code (US layout for the printable keys), or `nil` for a key without one (F1, shift…).
    init?(glfwKey code: Int) {
        switch code {
        case 32: self = .space
        case 257, 335: self = .return
        case 258: self = .tab
        case 256: self = .escape
        case 259: self = .delete
        case 261: self = .deleteForward
        case 262: self = .rightArrow
        case 263: self = .leftArrow
        case 264: self = .downArrow
        case 265: self = .upArrow
        case 266: self = .pageUp
        case 267: self = .pageDown
        case 268: self = .home
        case 269: self = .end
        case 48 ... 57, 97 ... 122: self = KeyEquivalent(Character(UnicodeScalar(UInt8(code))))
        case 65 ... 90: self = KeyEquivalent(Character(UnicodeScalar(UInt8(code + 32))))
        default: return nil
        }
    }
}

/// A key handler of a view.
struct KeyPressHandler {
    var keys: Set<KeyEquivalent>?
    var phases: KeyPress.Phases
    var action: @MainActor (KeyPress) -> KeyPress.Result

    func accepts(_ press: KeyPress) -> Bool {
        phases.contains(press.phase) && (keys?.contains(press.key) ?? true)
    }
}

/// Handles key presses while the view, or a view under it, has focus.
@MainActor
public struct _KeyPressModifier: ViewModifier {
    public typealias Body = Never

    var handler: KeyPressHandler

    public static func _makeView(
        modifier: _GraphValue<_KeyPressModifier>, inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs,
    ) -> _ViewOutputs {
        .makeModifier(
            name: "KeyPress", modifier: modifier, inputs: inputs, body: body,
            hitTest: { modifier, drawing, content in
                var node = HitTestNode.attaching(id: drawing.id, frame: drawing.bounds, content: content)
                node.handlers.keyPresses.append(modifier.handler)
                return node
            },
        )
    }
}

/// The kinds of submission `onSubmit` reacts to.
public struct SubmitTriggers: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }

    /// Return in a text field.
    public static let text = SubmitTriggers(rawValue: 1 << 0)
    /// Return in a search field.
    public static let search = SubmitTriggers(rawValue: 1 << 1)
}

/// Runs an action when Return is pressed under the view.
@MainActor
public struct _SubmitModifier: ViewModifier {
    public typealias Body = Never

    var triggers: SubmitTriggers
    var action: @MainActor () -> Void

    public static func _makeView(
        modifier: _GraphValue<_SubmitModifier>, inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs,
    ) -> _ViewOutputs {
        .makeModifier(
            name: "Submit", modifier: modifier, inputs: inputs, body: body,
            hitTest: { modifier, drawing, content in
                var node = HitTestNode.attaching(id: drawing.id, frame: drawing.bounds, content: content)
                node.handlers.submit = modifier.action
                return node
            },
        )
    }
}

public extension View {
    /// Runs `action` when `key` goes down (or repeats) while the view or a view under it has focus.
    func onKeyPress(
        _ key: KeyEquivalent, phases: KeyPress.Phases = [.down, .repeat],
        action: @escaping @MainActor () -> KeyPress.Result,
    ) -> some View {
        modifier(_KeyPressModifier(handler: KeyPressHandler(keys: [key], phases: phases, action: { _ in action() })))
    }

    /// Runs `action` for any of `keys`.
    func onKeyPress(
        keys: Set<KeyEquivalent>, phases: KeyPress.Phases = [.down, .repeat],
        action: @escaping @MainActor (KeyPress) -> KeyPress.Result,
    ) -> some View {
        modifier(_KeyPressModifier(handler: KeyPressHandler(keys: keys, phases: phases, action: action)))
    }

    /// Runs `action` for every key.
    func onKeyPress(
        phases: KeyPress.Phases = [.down, .repeat], action: @escaping @MainActor (KeyPress) -> KeyPress.Result,
    ) -> some View {
        modifier(_KeyPressModifier(handler: KeyPressHandler(keys: nil, phases: phases, action: action)))
    }

    /// Runs `action` when Return is pressed under the view and nothing handled it. Only a text field takes part:
    /// this framework has none yet, so the modifier is accepted and `action` runs for a focused view that is not a button.
    func onSubmit(of triggers: SubmitTriggers = .text, _ action: @escaping @MainActor () -> Void) -> some View {
        modifier(_SubmitModifier(triggers: triggers, action: action))
    }
}
