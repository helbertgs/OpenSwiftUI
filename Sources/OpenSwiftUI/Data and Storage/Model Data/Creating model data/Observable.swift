//
// Observable.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 22, 2023.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

#if canImport(Observation)
    // The toolchain's own `Observable` and `@Observable` macro; re-exported so `import OpenSwiftUI` is enough.
    @_exported import Observation
#else
    /// A type that emits notifications to observers when underlying data changes.
    ///
    /// Fallback used only when the toolchain has no `Observation` module (ADR 0002, R-19).
    public protocol Observable {}
#endif
