//
// AppGraph+Hosts.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@testable import OpenSwiftUI

extension AppGraph {
    /// The content of the first window the app declares, made from its entry. Every call makes a new host.
    func firstHost() -> (any WindowContent & ViewRendererHost)? {
        outputs.entries.wrappedValue.first.map { $0.makeRoot($0.environment) }
    }
}
