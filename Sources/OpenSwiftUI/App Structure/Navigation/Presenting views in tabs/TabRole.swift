//
// TabRole.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 10, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

// A value that defines the purpose of the tab.
public enum TabRole : Equatable, Hashable, Sendable {

    /// The search role.
    ///
    /// Searchable tab views will prefer to have the first tab with this
    /// role implement search. If no tabs are specified as the search
    /// tab, the tab view will apply search to all tabs, resetting search
    /// state as the selected tab changes.
    case search

    /// The prominent role.
    ///
    /// A tab role that provides prominent visual treatment to one of the
    /// tabs in supported tab bars. Only one tab can receive the prominent
    /// treatment. When there are no tabs with an explicit `.prominent` role,
    /// then a `.search` role tab may receive the prominent visual treatment
    /// by default.
    case prominent
}
