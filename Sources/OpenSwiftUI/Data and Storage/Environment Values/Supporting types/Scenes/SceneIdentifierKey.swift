//
// SceneIdentifierKey.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 2, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

private struct SceneIdentifierKey: EnvironmentKey {
    static let defaultValue: String? = nil
}

extension EnvironmentValues {
    public var sceneIdentifier: String? {
        get { self[SceneIdentifierKey.self] }
        set { self[SceneIdentifierKey.self] = newValue }
    }
}
