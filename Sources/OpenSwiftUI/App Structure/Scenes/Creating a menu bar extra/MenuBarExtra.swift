//
// MenuBarExtra.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation

/// A scene that renders itself as a persistent control in the system menu bar.
///
/// Use a `MenuBarExtra` when you want to provide access to commonly
/// used functionality, even when your app is not active.
///
///     @main
///     struct AppWithMenuBarExtra: App {
///         @AppStorage("showMenuBarExtra") private var showMenuBarExtra = true
///
///         var body: some Scene {
///             WindowGroup {
///                 ContentView()
///             }
///             MenuBarExtra(
///                 "App Menu Bar Extra", systemImage: "star",
///                 isInserted: $showMenuBarExtra)
///             {
///                 StatusMenu()
///             }
///         }
///     }
///
/// Or alternatively, to create a utility app that only shows in the menu bar.
///
///     @main
///     struct UtilityApp: App {
///         var body: some Scene {
///             MenuBarExtra("Utility App", systemImage: "hammer") {
///                 AppMenu()
///             }
///         }
///     }
///
/// An app that only shows in the menu bar will be automatically terminated if
/// the user removes the extra from the menu bar.
///
/// For apps that only show in the menu bar, a common behavior is for the app to
/// not display its icon in either the Dock or the application switcher.
/// To enable this behavior, set the
/// <doc://com.apple.documentation/documentation/BundleResources/Information-Property-List/LSUIElement>
/// flag in your app's
/// <doc://com.apple.documentation/documentation/BundleResources/Information-Property-List>
/// file to `true`.
///
/// For more complex or data rich menu bar extras, you can use the
/// ``MenuBarExtraStyle/window`` style, which displays a popover-like window
/// from the menu bar icon that contains standard controls. You define the
/// layout and contents of those controls with the content that you provide:
///
///     MenuBarExtra("Utility App", systemImage: "hammer") {
///         ScrollView {
///             LazyVGrid(...)
///         }
///     }
///     .menuBarExtraStyle(.window)
///
public struct MenuBarExtra<Label, Content> : Scene, ~Sendable where Label : View, Content : View {

    /// Creates a menu bar extra. The item will be displayed in the system
    /// menu bar when the specified binding is set to `true`. If the user
    /// removes the item from the menu bar, the binding will be set to `false`.
    ///
    /// - Parameters:
    ///   - isInserted: Whether the item is inserted in the menu bar.
    ///     The item may or may not be visible, depending on the number of items
    ///     present.
    ///   - content: A `View` to display when the user selects the item.
    ///   - label: A `View` to use as the label in the system menu bar.
    public init(isInserted: Binding<Bool>, @ContentBuilder content: () -> Content, @ContentBuilder label: () -> Label) {
        fatalError("Not implemented yet")
    }

    /// Creates a menu bar extra that will be displayed in the system menu bar,
    /// and defines the primary scene of an `App`.
    ///
    /// When this item is removed from the system menu bar by the user,
    /// the application will be automatically quit. As such, it should not be
    /// used in conjunction with other scene types in your `App`.
    ///
    /// - Parameters:
    ///   - content: A `View` to display when the user selects the item.
    ///   - label: A `View` to use as the label in the system menu bar.
    public init(@ContentBuilder content: () -> Content, @ContentBuilder label: () -> Label) {
        fatalError("Not implemented yet")
    }

    /// The content and behavior of the scene.
    ///
    /// For any scene that you create, provide a computed `body` property that
    /// defines the scene as a composition of other scenes. You can assemble a
    /// scene from built-in scenes that SwiftUI provides, as well as other
    /// scenes that you've defined.
    ///
    /// Swift infers the scene's ``SwiftUI/Scene/Body-swift.associatedtype``
    /// associated type based on the contents of the `body` property.
    public var body: Never {
        fatalError()
    }

    /// The type of scene that represents the body of this scene.
    ///
    /// When you create a custom scene, Swift infers this type from your
    /// implementation of the required ``SwiftUI/Scene/body-swift.property``
    /// property.
    public typealias Body = Never

    public static func _makeScene(scene: _GraphValue<MenuBarExtra<Label, Content>>, inputs: _SceneInputs) -> _SceneOutputs {
        fatalError("Not implemented yet")
    }
}

@available(macOS 13.0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
extension MenuBarExtra where Label == Text {

    /// Creates a menu bar extra with a key for a localized string to use as the
    /// label. The item will be displayed in the system menu bar when the
    /// specified binding is set to `true`. If the user removes the item from
    /// the menu bar, the binding will be set to `false`.
    ///
    /// - Parameters:
    ///   - titleKey: The title key to use for the label of the item.
    ///   - isInserted: Whether the item is inserted in the menu bar. The item
    ///     may or may not be visible, depending on the number of items present.
    ///   - content: A `View` to display when the user selects the item.
    public init(_ titleKey: LocalizedStringKey, isInserted: Binding<Bool>, @ContentBuilder content: () -> Content) {
        fatalError("Not implemented yet")
    }

    /// Creates a menu bar extra with a localized resource for a localized
    /// string to use as the label. The item will be displayed in the system
    /// menu bar when the specified binding is set to `true`. If the user
    /// removes the item from the menu bar, the binding will be set to `false`.
    ///
    /// - Parameters:
    ///   - titleResource: The title resource to use for the label of the item.
    ///   - isInserted: Whether the item is inserted in the menu bar. The item
    ///     may or may not be visible, depending on the number of items present.
    ///   - content: A `View` to display when the user selects the item.
    public init(_ titleResource: LocalizedStringResource, isInserted: Binding<Bool>, @ContentBuilder content: () -> Content) {
        fatalError("Not implemented yet")
    }

    /// Creates a menu bar extra with a string to use as the label. The item will
    /// be displayed in the system menu bar when the specified binding is set to
    /// `true`. If the user removes the item from the menu bar, the binding will
    /// be set to `false`.
    ///
    /// - Parameters:
    ///   - title: The string to use for the label of the item.
    ///   - isInserted: Whether the item is inserted in the menu bar. The item
    ///     may or may not be visible, depending on the number of items present.
    ///   - content: A `View` to display when the user selects the item.
    public init<S>(_ title: S, isInserted: Binding<Bool>, @ContentBuilder content: () -> Content) where S : StringProtocol {
        fatalError("Not implemented yet")
    }

    /// Creates a menu bar extra with a key for a localized string to use as the
    /// label. The extra defines the primary scene of an `App`.
    ///
    /// When this item is removed from the system menu bar by the user,
    /// the application will be automatically quit. As such, it should not be
    /// used in conjunction with other scene types in your `App`.
    ///
    /// - Parameters:
    ///   - titleKey: The title key to use for the label of the item.
    ///   - content: A `View` to display when the user selects the item.
    public init(_ titleKey: LocalizedStringKey, @ContentBuilder content: () -> Content) {
        fatalError("Not implemented yet")
    }

    /// Creates a menu bar extra with a localized resource for a localized
    /// string to use as the label. The extra defines the primary scene of an
    /// `App`.
    ///
    /// When this item is removed from the system menu bar by the user,
    /// the application will be automatically quit. As such, it should not be
    /// used in conjunction with other scene types in your `App`.
    ///
    /// - Parameters:
    ///   - titleResource: The title resource to use for the label of the item.
    ///   - content: A `View` to display when the user selects the item.
    public init(_ titleResource: LocalizedStringResource, @ContentBuilder content: () -> Content) {
        fatalError("Not implemented yet")
    }

    /// Creates a menu bar extra with a string to use as the label. The item
    /// defines the primary scene of an `App`.
    ///
    /// When this item is removed from the system menu bar by the user,
    /// the application will be automatically quit. As such, it should not be
    /// used in conjunction with other scene types in your `App`.
    ///
    /// - Parameters:
    ///   - title: The string to use for the label of the item.
    ///     as a `Menu`.
    ///   - content: A `View` to display when the user selects the item.
    public init<S>(_ title: S, @ContentBuilder content: () -> Content) where S : StringProtocol {
        fatalError("Not implemented yet")
    }
}

extension MenuBarExtra where Label == OpenSwiftUI.Label<Text, Image> {

    /// Creates a menu bar extra with a named image to use as the items label.
    /// The provided title will be used by the accessibility system.
    ///
    /// The item will be displayed in the system menu bar when the specified
    /// binding is set to `true`. If the user removes the item from the menu
    /// bar, the binding will be set to `false`.
    ///
    /// - Parameters:
    ///   - titleKey: The localized string key to use for the accessibility
    ///     label of the item.
    ///   - image: The name of an image in the app's bundle to use as the label.
    ///   - isInserted: Whether the item is inserted in the menu bar. The item
    ///     may or may not be visible, depending on the number of items present.
    ///   - content: A `View` to display when the user selects the item.
    public init(_ titleKey: LocalizedStringKey, image: String, isInserted: Binding<Bool>, @ContentBuilder content: () -> Content) {
        fatalError("Not implemented yet")
    }

    /// Creates a menu bar extra with a named image to use as the items label.
    /// The provided title will be used by the accessibility system.
    ///
    /// The item will be displayed in the system menu bar when the specified
    /// binding is set to `true`. If the user removes the item from the menu
    /// bar, the binding will be set to `false`.
    ///
    /// - Parameters:
    ///   - titleResource: The localized string resource to use for the
    ///     accessibility label of the item.
    ///   - image: The name of an image in the app's bundle to use as the label.
    ///   - isInserted: Whether the item is inserted in the menu bar. The item
    ///     may or may not be visible, depending on the number of items present.
    ///   - content: A `View` to display when the user selects the item.
    public init(_ titleResource: LocalizedStringResource, image: String, isInserted: Binding<Bool>, @ContentBuilder content: () -> Content) {
        fatalError("Not implemented yet")
    }

    /// Creates a menu bar extra with a named image to use as the items label.
    /// The provided title will be used by the accessibility system.
    ///
    /// The item will be displayed in the system menu bar when the specified
    /// binding is set to `true`. If the user removes the item from the menu
    /// bar, the binding will be set to `false`.
    ///
    /// - Parameters:
    ///   - title: The string to use for the accessibility label of the item.
    ///   - image: The name of an image in the app's bundle to use as the label.
    ///   - isInserted: Whether the item is inserted in the menu bar. The item
    ///     may or may not be visible, depending on the number of items present.
    ///   - content: A `View` to display when the user selects the item.
    public init<S>(_ title: S, image: String, isInserted: Binding<Bool>, @ContentBuilder content: () -> Content) where S : StringProtocol {
        fatalError("Not implemented yet")
    }

    /// Creates a menu bar extra with a system image to use as the items label.
    /// The provided title will be used by the accessibility system.
    ///
    /// The item will be displayed in the system menu bar when the specified
    /// binding is set to `true`. If the user removes the item from the menu
    /// bar, the binding will be set to `false`.
    ///
    /// - Parameters:
    ///   - titleKey: The localized string key to use for the accessibility
    ///     label of the item.
    ///   - systemImage: The name of a system image to use as the label.
    ///   - isInserted: Whether the item is inserted in the menu bar. The item
    ///     may or may not be visible, depending on the number of items present.
    ///   - content: A `View` to display when the user selects the item.
    public init(_ titleKey: LocalizedStringKey, systemImage: String, isInserted: Binding<Bool>, @ContentBuilder content: () -> Content) {
        fatalError("Not implemented yet")
    }

    /// Creates a menu bar extra with a system image to use as the items label.
    /// The provided title will be used by the accessibility system.
    ///
    /// The item will be displayed in the system menu bar when the specified
    /// binding is set to `true`. If the user removes the item from the menu
    /// bar, the binding will be set to `false`.
    ///
    /// - Parameters:
    ///   - titleResource: The localized string resource to use for the
    ///     accessibility label of the item.
    ///   - systemImage: The name of a system image to use as the label.
    ///   - isInserted: Whether the item is inserted in the menu bar. The item
    ///     may or may not be visible, depending on the number of items present.
    ///   - content: A `View` to display when the user selects the item.
    public init(_ titleResource: LocalizedStringResource, systemImage: String, isInserted: Binding<Bool>, @ContentBuilder content: () -> Content) {
        fatalError("Not implemented yet")
    }

    /// Creates a menu bar extra with a system image to use as the items label.
    /// The provided title will be used by the accessibility system.
    ///
    /// The item will be displayed in the system menu bar when the specified
    /// binding is set to `true`. If the user removes the item from the menu
    /// bar, the binding will be set to `false`.
    ///
    /// - Parameters:
    ///   - title: The string to use for the accessibility label of the item.
    ///   - systemImage: The name of a system image to use as the label.
    ///   - isInserted: Whether the item is inserted in the menu bar. The item
    ///     may or may not be visible, depending on the number of items present.
    ///   - content: A `View` to display when the user selects the item.
    public init<S>(_ title: S, systemImage: String, isInserted: Binding<Bool>, @ContentBuilder content: () -> Content) where S : StringProtocol {
        fatalError("Not implemented yet")
    }

    /// Creates a menu bar extra with a named image to use as the items label.
    /// The provided title will be used by the accessibility system.
    ///
    /// The item defines the primary scene of an `App`.
    ///
    /// When this item is removed from the system menu bar by the user,
    /// the application will be automatically quit. As such, it should not be
    /// used in conjunction with other scene types in your `App`.
    ///
    /// - Parameters:
    ///   - titleKey: The localized string key to use for the accessibility
    ///     label of the item.
    ///   - image: The name of an image in the app's bundle to use as the label.
    ///   - content: A `View` to display when the user selects the item.
    public init(_ titleKey: LocalizedStringKey, image: String, @ContentBuilder content: () -> Content) {
        fatalError("Not implemented yet")
    }

    /// Creates a menu bar extra with a named image to use as the items label.
    /// The provided title will be used by the accessibility system.
    ///
    /// The item defines the primary scene of an `App`.
    ///
    /// When this item is removed from the system menu bar by the user,
    /// the application will be automatically quit. As such, it should not be
    /// used in conjunction with other scene types in your `App`.
    ///
    /// - Parameters:
    ///   - titleResource: The localized string resource to use for the
    ///     accessibility label of the item.
    ///   - image: The name of an image in the app's bundle to use as the label.
    ///   - content: A `View` to display when the user selects the item.
    public init(_ titleResource: LocalizedStringResource, image: String, @ContentBuilder content: () -> Content) {
        fatalError("Not implemented yet")
    }

    /// Creates a menu bar extra with a named image to use as the items label.
    /// The provided title will be used by the accessibility system.
    ///
    /// The item defines the primary scene of an `App`.
    ///
    /// When this item is removed from the system menu bar by the user,
    /// the application will be automatically quit. As such, it should not be
    /// used in conjunction with other scene types in your `App`.
    ///
    /// - Parameters:
    ///   - title: The string to use for the accessibility label of the item.
    ///   - image: The name of an image in the app's bundle to use as the label.
    ///   - content: A `View` to display when the user selects the item.
    public init<S>(_ title: S, image: String, @ContentBuilder content: () -> Content) where S : StringProtocol {
        fatalError("Not implemented yet")
    }

    /// Creates a menu bar extra with a system image to use as the items label.
    /// The provided title will be used by the accessibility system.
    ///
    /// The item defines the primary scene of an `App`.
    ///
    /// When this item is removed from the system menu bar by the user,
    /// the application will be automatically quit. As such, it should not be
    /// used in conjunction with other scene types in your `App`.
    ///
    /// - Parameters:
    ///   - titleKey: The localized string key to use for the accessibility
    ///     label of the item.
    ///   - systemImage: The name of a system image to use as the label.
    ///   - content: A `View` to display when the user selects the item.
    public init(_ titleKey: LocalizedStringKey, systemImage: String, @ContentBuilder content: () -> Content) {
        fatalError("Not implemented yet")
    }

    /// Creates a menu bar extra with a system image to use as the items label.
    /// The provided title will be used by the accessibility system.
    ///
    /// The item defines the primary scene of an `App`.
    ///
    /// When this item is removed from the system menu bar by the user,
    /// the application will be automatically quit. As such, it should not be
    /// used in conjunction with other scene types in your `App`.
    ///
    /// - Parameters:
    ///   - titleResource: The localized string resource to use for the
    ///     accessibility label of the item.
    ///   - systemImage: The name of a system image to use as the label.
    ///   - content: A `View` to display when the user selects the item.
    public init(_ titleResource: LocalizedStringResource, systemImage: String, @ContentBuilder content: () -> Content) {
        fatalError("Not implemented yet")
    }

    /// Creates a menu bar extra with a system image to use as the items label.
    /// The provided title will be used by the accessibility system.
    ///
    /// The item defines the primary scene of an `App`.
    ///
    /// When this item is removed from the system menu bar by the user,
    /// the application will be automatically quit. As such, it should not be
    /// used in conjunction with other scene types in your `App`.
    ///
    /// - Parameters:
    ///   - title: The string to use for the accessibility label of the item.
    ///   - systemImage: The name of a system image to use as the label.
    ///   - content: A `View` to display when the user selects the item.
    public init<S>(_ title: S, systemImage: String, @ContentBuilder content: () -> Content) where S : StringProtocol {
        fatalError("Not implemented yet")
    }
}

extension MenuBarExtra where Label == OpenSwiftUI.Label<Text, Image> {

    /// Creates a menu bar extra with an image to use as the items label.
    /// The provided title will be used by the accessibility system.
    ///
    /// The item will be displayed in the system menu bar when the specified
    /// binding is set to `true`. If the user removes the item from the menu
    /// bar, the binding will be set to `false`.
    ///
    /// - Parameters:
    ///   - titleKey: The localized string key to use for the accessibility
    ///     label of the item.
    ///   - image: The image resource to use as the label.
    ///   - isInserted: Whether the item is inserted in the menu bar. The item
    ///     may or may not be visible, depending on the number of items present.
    ///   - content: A `View` to display when the user selects the item.
    public init(_ titleKey: LocalizedStringKey, image: ImageResource, isInserted: Binding<Bool>, @ContentBuilder content: () -> Content) {
        fatalError("Not implemented yet")
    }

    /// Creates a menu bar extra with an image to use as the items label.
    /// The provided title will be used by the accessibility system.
    ///
    /// The item will be displayed in the system menu bar when the specified
    /// binding is set to `true`. If the user removes the item from the menu
    /// bar, the binding will be set to `false`.
    ///
    /// - Parameters:
    ///   - titleResource: The localized string resource to use for the
    ///     accessibility label of the item.
    ///   - image: The image resource to use as the label.
    ///   - isInserted: Whether the item is inserted in the menu bar. The item
    ///     may or may not be visible, depending on the number of items present.
    ///   - content: A `View` to display when the user selects the item.
    public init(_ titleResource: LocalizedStringResource, image: ImageResource, isInserted: Binding<Bool>, @ContentBuilder content: () -> Content) {
        fatalError("Not implemented yet")
    }

    /// Creates a menu bar extra with an image to use as the items label.
    /// The provided title will be used by the accessibility system.
    ///
    /// The item will be displayed in the system menu bar when the specified
    /// binding is set to `true`. If the user removes the item from the menu
    /// bar, the binding will be set to `false`.
    ///
    /// - Parameters:
    ///   - title: The string to use for the accessibility label of the item.
    ///   - image: The image resource to use as the label.
    ///   - isInserted: Whether the item is inserted in the menu bar. The item
    ///     may or may not be visible, depending on the number of items present.
    ///   - content: A `View` to display when the user selects the item.
    public init<S>(_ title: S, image: ImageResource, isInserted: Binding<Bool>, @ContentBuilder content: () -> Content) where S : StringProtocol {
        fatalError("Not implemented yet")
    }

    /// Creates a menu bar extra with an image to use as the items label.
    /// The provided title will be used by the accessibility system.
    ///
    /// The item defines the primary scene of an `App`.
    ///
    /// When this item is removed from the system menu bar by the user,
    /// the application will be automatically quit. As such, it should not be
    /// used in conjunction with other scene types in your `App`.
    ///
    /// - Parameters:
    ///   - titleKey: The localized string key to use for the accessibility
    ///     label of the item.
    ///   - image: The image resource to use as the label.
    ///   - content: A `View` to display when the user selects the item.
    public init(_ titleKey: LocalizedStringKey, image: ImageResource, @ContentBuilder content: () -> Content) {
        fatalError("Not implemented yet")
    }

    /// Creates a menu bar extra with an image to use as the items label.
    /// The provided title will be used by the accessibility system.
    ///
    /// The item defines the primary scene of an `App`.
    ///
    /// When this item is removed from the system menu bar by the user,
    /// the application will be automatically quit. As such, it should not be
    /// used in conjunction with other scene types in your `App`.
    ///
    /// - Parameters:
    ///   - titleResource: The localized string resource to use for the
    ///     accessibility label of the item.
    ///   - image: The image resource to use as the label.
    ///   - content: A `View` to display when the user selects the item.
    public init(_ titleResource: LocalizedStringResource, image: ImageResource, @ContentBuilder content: () -> Content) {
        fatalError("Not implemented yet")
    }

    /// Creates a menu bar extra with an image to use as the items label.
    /// The provided title will be used by the accessibility system.
    ///
    /// The item defines the primary scene of an `App`.
    ///
    /// When this item is removed from the system menu bar by the user,
    /// the application will be automatically quit. As such, it should not be
    /// used in conjunction with other scene types in your `App`.
    ///
    /// - Parameters:
    ///   - title: The string to use for the accessibility label of the item.
    ///   - image: The image resource to use as the label.
    ///   - content: A `View` to display when the user selects the item.
    public init<S>(_ title: S, image: ImageResource, @ContentBuilder content: () -> Content) where S : StringProtocol {
        fatalError("Not implemented yet")
    }
}
