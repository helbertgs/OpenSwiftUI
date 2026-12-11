//
// Button.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

/// A control that runs an action when it is clicked, or when it has the keyboard focus and Space or Return is pressed.
///
/// This is the behavior and the `plain` look: the label as it is. Styled buttons (`buttonStyle`) come with the controls.
@MainActor
public struct Button<Label: View>: View {
    var action: @MainActor () -> Void
    var label: Label

    public init(action: @escaping @MainActor () -> Void, @ViewBuilder label: () -> Label) {
        self.action = action
        self.label = label()
    }

    public var body: some View {
        let action = action
        return label
            .onTapGesture { action() }
            .focusable()
            .onKeyPress(keys: [.space, .return], phases: .down) { _ in
                action()
                return .handled
            }
    }
}

public extension Button where Label == Text {
    /// A button with a text label.
    init(_ title: String, action: @escaping @MainActor () -> Void) {
        self.init(action: action) { Text(title) }
    }
}
