//
// TabViewBottomAccessoryPlacement.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 10, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A placement of the bottom accessory in a tab view. You can use this to
/// adjust the content of the accessory view based on the placement.
///
/// The following example shows playback controls when the view is inline,
/// and an expanded slider player view when the view is expanded.
///
///     struct MusicPlaybackView: View {
///         @Environment(\.tabViewBottomAccessoryPlacement) var placement
///
///         var body: some View {
///             switch placement {
///             case .inline:
///                 ControlsPlaybackView()
///             case .expanded:
///                 SliderPlaybackView()
///         }
///     }
///
/// You can set the `TabView` bottom accessory using
/// ``View/tabViewBottomAccessory(content:)``
///
///     TabView {
///         Tab("Home", systemImage: "house") {
///             HomeView()
///         }
///
///         Tab("Alerts", systemImage: "bell") {
///             AlertsView()
///         }
///
///         TabSection("Categories") {
///             Tab("Climate", systemImage: "fan") {
///                 ClimateView()
///             }
///
///             Tab("Lights", systemImage: "lightbulb") {
///                 LightsView()
///             }
///         }
///     }
///     .tabViewBottomAccessory {
///         HomeStatusView()
///     }
///
public enum TabViewBottomAccessoryPlacement : Equatable, Hashable, Sendable {

    /// The view is displayed in line with the bottom tab bar.
    case inline

    /// The bar is expanded on top of the bottom tab bar, if there is a
    /// bottom tab bar, or at the bottom of the tab's content view.
    case expanded
}
