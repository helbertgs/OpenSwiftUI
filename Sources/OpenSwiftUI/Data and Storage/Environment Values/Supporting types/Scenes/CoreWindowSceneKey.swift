//
// CoreWindowSceneKey.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 2, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

private struct CoreWindowSceneKey: @MainActor EnvironmentKey {
    static func _valuesEqual(_ lhs: AnyObject?, _ rhs: AnyObject?) -> Bool {
        guard let lhs, let rhs else { return false }
        return ObjectIdentifier(lhs) == ObjectIdentifier(rhs)
    }
    
    @MainActor
    static let defaultValue: AnyObject? = nil
}

extension EnvironmentValues {

    @MainActor
    public var coreWindowScene: AnyObject? {
        get { self[CoreWindowSceneKey.self] }
        set { self[CoreWindowSceneKey.self] = newValue }
    }
}
