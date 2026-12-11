//
// TabView.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 10, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A view that switches between multiple child views using interactive user
/// interface elements.
///
/// To create a user interface with tabs, place instances of ``Tab``  in a
/// `TabView`. On iOS, you can also use one of the badge modifiers, like
/// ``TabContent/badge(_:)``, to assign a badge to each of the tabs.
///
/// The following example creates a tab view with three tabs, each presenting a
/// custom child view. The first tab has a numeric badge and the third has a
/// string badge.
///
///     TabView {
///         Tab("Received", systemImage: "tray.and.arrow.down.fill") {
///             ReceivedView()
///         }
///         .badge(2)
///
///         Tab("Sent", systemImage: "tray.and.arrow.up.fill") {
///             SentView()
///         }
///
///         Tab("Account", systemImage: "person.crop.circle.fill") {
///             AccountView()
///         }
///         .badge("!")
///     }
///
/// ![A tab bar with three tabs, each with an icon image and a text label.
/// The first and third tabs have badges.](TabView-1)
///
/// To programmatically select different tabs, use the
/// ``init(selection:content:)`` initializer. You can assign a selection
/// value to each tab using a `Tab` initializer that takes a value. Each
/// tab should have a unique selection value and all tabs should have the
/// same selection value type. When people select a tab in the tab view,
/// the tab view updates the selection binding to the value of the currently
/// selected tab.
///
/// The following example creates a tab view that supports programatic selection
/// and has 3 tabs.
///
///     TabView(selection: $selection) {
///         Tab("Received", systemImage: "tray.and.arrow.down.fill", value: 0) {
///             ReceivedView()
///         }
///
///         Tab("Sent", systemImage: "tray.and.arrow.up.fill", value: 1) {
///             SentView()
///         }
///
///         Tab("Account", systemImage: "person.crop.circle.fill", value: 2) {
///             AccountView()
///         }
///     }
///
/// You can use the ``TabViewStyle/page`` style to display a tab view with
/// multiple scrolling pages of content.
///
/// The following example uses a `ForEach` to create a scrolling tab view
/// that shows the temperatures of various cities.
///
///     TabView {
///         ForEach(cities) { city in
///             TemperatureView(city)
///         }
///     }
///     .tabViewStyle(.page)
///
/// ### Using tab sections
///
/// The ``TabViewStyle/sidebarAdaptable`` style supports
/// declaring a secondary tab hierarchy by grouping tabs with a ``TabSection``.
///
/// On iPadOS, tab sections appear in both the sidebar and the tab bar. On
/// iOS and the horizontally compact size class on iPadOS, secondary tabs appear
/// in the tab bar. When secondary tabs appear in the tab bar, the section
/// header doesn’t appear in the tab bar. Consider limiting the number of tabs
/// on iOS and the iPadOS horizontal compact size class so all tabs fit in the
/// tab bar.
///
/// The following example has 5 tabs, three of which are grouped within a
/// ``TabSection``.
///
///     TabView {
///         Tab("Requests", systemImage: "paperplane") {
///             RequestsView()
///         }
///
///         Tab("Account", systemImage: "person.crop.circle.fill") {
///             AccountView()
///         }
///
///         TabSection("Messages") {
///             Tab("Received", systemImage: "tray.and.arrow.down.fill") {
///                 ReceivedView()
///             }
///
///             Tab("Sent", systemImage: "tray.and.arrow.up.fill") {
///                 SentView()
///             }
///
///             Tab("Drafts", systemImage: "pencil") {
///                 DraftsView()
///             }
///         }
///     }
///     .tabViewStyle(.sidebarAdaptable)
///
/// ### Changing tab structure between horizontal and regular size classes
///
/// The following example shows a `TabView` with 4 tabs in compact and
/// 5 tabs in regular. In compact, one of the tabs is a 'Browse' tab that
/// displays a custom list view. This list view allows navigating to the destinations
/// that are contained within the 'Library' and 'Playlists' sections in the
/// horizontally regular size class. The navigation path and the selection state
/// are updated when the number of tabs changes.
///
///     struct BrowseTabExample: View {
///         @Environment(\.horizontalSizeClass) var sizeClass
///
///         @State private var selection: MusicTab = .listenNow
///         @State private var browseTabPath: [MusicTab] = []
///         @State private var playlists = [
///             Playlist("All Playlists"), Playlist("Running"),
///         ]
///
///         var body: some View {
///                 TabView(selection: $selection) {
///                     Tab("Listen Now", systemImage: "play.circle", value: .listenNow) {
///                         ListenNowView()
///                     }
///
///                     Tab("Radio", systemImage: "dot.radiowaves.left.and.right", value: .radio) {
///                         RadioView()
///                     }
///
///                     Tab("Search", systemImage: "magnifyingglass", value: .search) {
///                         SearchDetailView()
///                     }
///
///                     Tab("Browse", systemImage: "list.bullet", value: .browse) {
///                         LibraryView(path: $browseTabPath)
///                     }
///                     .hidden(sizeClass != .compact)
///
///                     TabSection("Library") {
///                         Tab("Recently Added", systemImage: "clock", value: MusicTab.library(.recentlyAdded)) {
///                             RecentlyAddedView()
///                         }
///
///                         Tab("Artists", systemImage: "music.mic", value: MusicTab.library(.artists)) {
///                             ArtistsView()
///                         }
///                     }
///                     .hidden(sizeClass == .compact)
///
///                     TabSection("Playlists") {
///                         ForEach(playlists) { playlist in
///                             Tab(playlist.name, image: playlist.image, value: MusicTab.playlists(playlist)) {
///                                 playlist.detailView()
///                             }
///                         }
///                     }
///                     .hidden(sizeClass == .compact)
///                 }
///                 .tabViewStyle(.sidebarAdaptable)
///                 .onChange(of: sizeClass, initial: true) { _, sizeClass in
///                     if sizeClass == .compact && selection.showInBrowseTab {
///                         browseTabPath = [selection]
///                         selection = .browse
///                     } else if sizeClass == .regular && selection == .browse {
///                         selection = browseTabPath.last ?? .library(.recentlyAdded)
///                     }
///                 }
///             }
///         }
///     }
///
///     struct LibraryView: View {
///         @Binding var path: [MusicTab]
///
///         var body: some View {
///             NavigationStack(path: $path) {
///                 List {
///                     ForEach(MusicLibraryTab.allCases, id: \.self) { tab in
///                         NavigationLink(tab.rawValue, value: MusicTab.library(tab))
///                     }
///                     // Code to add playlists here
///                 }
///                 .navigationDestination(for: MusicTab.self) { tab in
///                     tab.detail()
///                 }
///             }
///         }
///     }
///
/// ### Adding support for customization
///
/// You can allow people to customize the tabs in a `TabView` by using
/// `sidebarAdaptable` style with the ``View/tabViewCustomization(_:)``
/// modifier. Customization allows people to drag tabs from the sidebar to the
/// tab bar, hide tabs, and rearrange tabs in the sidebar.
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
/// You can use `@AppStorage` or `@SceneStorage` to automatically persist
/// any visibility or section order customizations a person makes.
///
/// The following example supports customizing all 4 tabs in the tab view
/// and uses `@AppStorage` to persist the customizations a person makes.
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
public struct TabView<SelectionValue, Content> : View, Sendable where SelectionValue : Hashable, Content : View {

    /// Creates a tab view that uses a builder to create and specify
    /// selection values for its tabs.
    ///
    /// - Parameters:
    ///     - selection: The selection in the TabView. The value of this
    ///         binding must match the `value` of the tabs in `content`.
    ///     - content: The ``Tab`` content.
    public init<C>(selection: Binding<SelectionValue>, @TabContentBuilder<SelectionValue> content: () -> C) where Content == TabContentBuilder<SelectionValue>.Content<C>, C : TabContent {
        fatalError("Not implemented yet")
    }

    /// The content and behavior of the view.
    ///
    /// When you implement a custom view, you must implement a computed
    /// `body` property to provide the content for your view. Return a view
    /// that's composed of built-in views that SwiftUI provides, plus other
    /// composite views that you've already defined:
    ///
    ///     struct MyView: View {
    ///         var body: some View {
    ///             Text("Hello, World!")
    ///         }
    ///     }
    ///
    /// For more information about composing views and a view hierarchy,
    /// see <doc:Declaring-a-Custom-View>.
    nonisolated public var body: some View  {
        fatalError("Not implemented yet")
    }

    /// The type of view representing the body of this view.
    ///
    /// When you create a custom view, Swift infers this type from your
    /// implementation of the required ``View/body-swift.property`` property.
    public typealias Body = Never
}

extension TabView where SelectionValue == Int {

    public init(@ContentBuilder content: () -> Content) {
        fatalError("Not implemented yet")
    }
}

extension TabView {

    /// Creates a tab view that uses a builder to create its tabs.
    ///
    /// - Parameters:
    ///     - content: The ``Tab`` content.
    public init<C>(@TabContentBuilder<Never> content: () -> C) where SelectionValue == Never, Content == TabContentBuilder<Never>.Content<C>, C : TabContent {
        fatalError("Not implemented yet")
    }
}
