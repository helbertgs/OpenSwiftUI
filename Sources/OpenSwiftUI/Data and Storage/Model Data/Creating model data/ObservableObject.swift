//
// ObservableObject.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Jul 17, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenCombine

/// Re-exported so that `import OpenSwiftUI` is enough to declare an observable object.
///
/// Kept only while `ReexportAmbiguityTests` proves it does not clash with `import OpenCombine` (ADR 0002, Q-14).
public typealias ObservableObject = OpenCombine.ObservableObject

/// Re-exported with ``ObservableObject``.
public typealias Published = OpenCombine.Published
