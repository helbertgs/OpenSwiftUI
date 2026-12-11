//
// TabViewCustomization.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 10, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// The customizations a person makes to an adaptable sidebar tab view.
///
/// By default, if a person hasn't made customizations, tabs appear
/// according to the default builder visibilities and sections appear in
/// the order you declare in the tab view's tab builder.
///
/// You can change the default visibility by using the
/// ``TabContent/defaultVisibility(_:for:)`` with a
/// ``AdaptableTabBarPlacement/sidebar`` placement.
///
/// You can change the default section order by changing the order
/// in the builder. If there's an existing persisted customization,
/// reset the order by calling
/// ``TabViewCustomization/SectionCustomization/resetTabOrder()``
/// when you change the order.
///
/// All tabs and tab sections that support customization need to have
/// a customization ID. You can mark a tab as being non-customizable
/// by specifying a ``TabCustomizationBehavior/disabled`` behavior
/// in all adaptable tab bar placements
/// using ``TabContent/customizationBehavior(_:for:)-2u727``.
///
/// On macOS, a default interaction is provided for reordering sections but
/// not for controlling the visibility of individual tabs. A custom
/// experience should be provided if desired by setting the visibility of
/// the tab on the customization.
///
/// The following code example uses `@AppStorage` to automatically persist
/// any visibility or section order customizations a person makes.
///
///     @AppStorage
///     private var customization: TabViewCustomization
///
///     TabView {
///         Tab("Home", systemImage: "house") {
///             MyHomeView()
///         }
///         .customizationID("com.myApp.home")
///
///         Tab("Reports", systemImage: "chart.bar") {
///             MyReportsView()
///         }
///         .customizationID("com.myApp.reports")
///
///         TabSection("Categories") {
///             Tab("Climate", systemImage: "fan") {
///                 ClimateView()
///             }
///             .customizationID("com.myApp.climate")
///
///             Tab("Lights", systemImage: "lightbulb") {
///                 LightsView()
///             }
///             .customizationID("com.myApp.lights")
///         }
///         .customizationID("com.myApp.browse")
///     }
///     .tabViewStyle(.sidebarAdaptable)
///     .tabViewCustomization($customization)
///
public struct TabViewCustomization : Equatable, Sendable, Codable {

    /// Creates an empty tab sidebar customization.
    ///
    /// To set this customization on a tab view, use
    /// the ``View/tabViewCustomization(_:)`` modifier.
    ///
    /// With an empty customization, tabs will be visible according to the default
    /// builder visibilities, and sections will be ordered in the order declared in
    /// the tab view's tab builder.
    ///
    /// You can specify a default visibility for the tab in the tab bar
    /// and sidebar by attaching
    /// ``TabContent/defaultVisibility(_:for:)-17xo7``
    /// to the tab.
    ///
    /// You can change the default section order by changing the order
    /// in the builder. If there's an existing persisted customization,
    /// reset the order by calling
    /// ``TabViewCustomization/SectionCustomization/resetTabOrder()``
    /// when you change the order.
    public init() {
    }

    /// The customization of the tab, identified by its customization identifier.
    ///
    /// You can imperatively set properties by subscripting with the tab ID.
    /// The following example sets the tab's sidebar visibility:
    ///
    ///     customization[tab: "com.myApp.alerts"].sidebarVisibility = .hidden
    ///
    public subscript(tab id: String) -> TabViewCustomization.TabCustomization {
        .init()
    }

    /// The customization of the section, identified by its customization identifier.
    ///
    /// Section tab order can be read by subscripting with the tab section's id:
    ///
    ///     let order = customization[section: "com.myApp.categories"].tabOrder
    ///
    /// To reset the order of an individual section, use
    /// ``TabViewCustomization/SectionCustomization/resetTabOrder()``.
    /// To reset the order of all sections, use
    /// ``TabViewCustomization/resetSectionOrder()``.
    public subscript(section id: String) -> TabViewCustomization.SectionCustomization {
        .init()
    }

    /// Resets all tab sidebar visibilities back to the default, preserving the
    /// section customizations.
    public mutating func resetVisibility() {
    }

    /// Resets ordering back to the default for all sections, preserving the
    /// customized tab visibilities.
    public mutating func resetSectionOrder() {
    }
}

extension TabViewCustomization {

    /// The customizations a user has made to a ``Tab``.
    public struct TabCustomization : Equatable, Codable, Hashable, Sendable {

        /// The visibility of the tab in the sidebar.
        ///
        /// Visibility can be set imperatively by subscripting with the tab's id:
        ///
        ///     customization[tab: "com.myApp.alerts"].sidebarVisibility = .hidden
        ///
        /// You can change the default visibility by using
        /// ``TabContent/defaultVisibility(_:for)`` with a
        /// ``AdaptableTabBarPlacement.sidebar`` placement.
        ///
        ///     Tab("Alerts", systemImage: "bell", value: .alerts) {
        ///         AlertsView()
        ///     }
        ///     .customizationID("com.myApp.alerts")
        ///     .defaultVisibility(.hidden, for: .sidebar)
        ///
        /// If the ID isn't associated with a tab or the tab has not been
        /// customized, a default value of `.automatic` is returned.
        public var sidebarVisibility: Visibility {
            .automatic
        }
    }
}

extension TabViewCustomization {

    /// The customizations a user has made to a ``TabSection``.
    public struct SectionCustomization : Equatable, Hashable, Sendable {

        /// The order customization for the tabs in a section,
        /// identified by customization identifier.
        ///
        /// Identifiers can be associated with a `Tab` or `TabSection` using the
        /// `customizationID(_:)` modifier.
        ///
        ///     TabSection("Categories") {
        ///         Tab("Climate", systemImage: "fan") {
        ///             ClimateView()
        ///         }
        ///         .customizationID("com.myApp.climate")
        ///
        ///         Tab("Lights", systemImage: "lightbulb") {
        ///             LightsView()
        ///         }
        ///         .customizationID("com.myApp.lights")
        ///     }
        ///     .customizationID("com.myApp.categories")
        ///
        /// Section tab order can be read by subscripting the customization
        /// with the tab section's id:
        ///
        ///     let order = customization[section: "com.myApp.categories"].tabOrder
        ///
        /// If the section has been customized, this returns the current order
        /// for all the tabs in the section, including tabs that have not been
        /// customized. If the section has not been customized or the identifier
        /// does not correspond to a section, the order will be nil to indicate
        /// the tab order matches that of the builder.
        public var tabOrder: [String]?

        init(tabOrder: [String]? = nil) {
            self.tabOrder = tabOrder
        }

        /// Resets the order of the tabs in the section back to the default.
        public mutating func resetTabOrder() {

        }
    }
}
