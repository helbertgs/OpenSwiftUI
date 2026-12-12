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
struct MyApp: App {
    var body: some Scene {
        Window("OpenSwiftUI", id: "open-swiftui") {
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.blue)
                .frame(width: 100, height: 100, alignment: .center)
                .onTapGesture {
                    print("Hello, World!")
                }
        }
        .defaultSize(Size3D(width: 900, height: 450))
    }
}
