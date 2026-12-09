//
// MyApp.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Oct 09, 2024.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import OpenSwiftUI

@main
struct MyApp : App {
    var body: some Scene {
        Window("OpenSwiftUI", id: "open-swiftui") {
            Text("Hello, World!")
                .foregroundColor(Color.white)
        }
        .defaultSize(Size3D(width: 900, height: 450))
    }
}
