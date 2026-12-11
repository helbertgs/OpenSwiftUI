//
// TabCustomizationBehavior.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 10, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// The customization behavior of customizable tab view content.
///
/// Use this type in conjunction with the
/// ``TabContent/customizationBehavior(_:for:)`` modifier.
public enum TabCustomizationBehavior : Equatable, Hashable, Sendable {

    /// The automatic customization behavior.
    ///
    /// Items with this behavior can be added, removed, or reordered.
    case automatic
}
