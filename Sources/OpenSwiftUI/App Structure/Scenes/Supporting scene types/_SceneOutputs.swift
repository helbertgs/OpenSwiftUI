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
}
