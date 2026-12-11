//
// Windowing.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

/// The namespace of the window-system adapters (ADR 0002, section 21.1).
///
/// A class with a private initializer, so it only names things; the adapters are nested types.
final class Windowing {
    private init() {}

    /// The GLFW adapter: ``System`` talks to the C API, ``Platform`` owns it and applies the policies.
    final class GLFW {
        private init() {}
    }
}
