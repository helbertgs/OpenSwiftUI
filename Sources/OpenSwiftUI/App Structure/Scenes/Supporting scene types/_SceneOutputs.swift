//
// _SceneOutputs.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Oct 11, 2023.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT 

import Foundation
import OpenSpatial

/// The result of `_makeScene`, containing the scene's view graph and window metadata.
public struct _SceneOutputs {
    var id: Attribute<String>
    var title: Attribute<Text?>
    var position: Attribute<Point3D>
    var size: Attribute<Size3D>
    var environmentValues: Attribute<EnvironmentValues>
    var preferenceValues: Attribute<PreferenceValues>

    /// The host of the scene's root view, for the scenes that show one (`Window`, `WindowGroup`).
    ///
    /// The host owns the `ViewGraph` of the content. The window that shows it is created when the app runs
    /// (``AppSceneGraph/openWindows(using:in:)``), not when the scene is built.
    var host: (_View & ViewRendererHost)? = nil
}
