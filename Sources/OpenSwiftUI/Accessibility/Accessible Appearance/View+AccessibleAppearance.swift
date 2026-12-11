//
// View+AccessibleAppearance.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Sep 19, 2024.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

public extension View {
    // MARK: - Managing color

    /// Sets whether this view should ignore the system Smart Invert setting.
    /// Use this modifier to suppress Smart Invert in a view that shouldn’t be inverted. Or pass an active argument of false to begin following the Smart Invert setting again when it was previously disabled.
    /// - Parameter active: A true value ignores the system Smart Invert setting. A false value follows the system setting.
    /// - Returns: The modified view.
    nonisolated func accessibilityIgnoresInvertColors(_: Bool = true) -> some View {
        fatalError()
    }

    // MARK: - Enlarging content

    /// Adds a default large content view to be shown by the large content viewer.
    /// - Returns: The modified view.
    nonisolated func accessibilityShowsLargeContentViewer() -> some View {
        fatalError()
    }

    /// Adds a custom large content view to be shown by the large content viewer.
    /// - Returns: The modified view.
    nonisolated func accessibilityShowsLargeContentViewer(
        @ViewBuilder _: () -> some View,
    ) -> some View {
        fatalError()
    }
}
