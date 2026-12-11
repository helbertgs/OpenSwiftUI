//
// SceneEntry.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

/// What a scene says about one window: a value, not a window.
///
/// `_makeScene` returns entries and never creates a window or a host. The platform reads the entries, and for each one it
/// asks ``makeRoot`` for the content to show.
struct SceneEntry {
    /// What kind of scene declared the entry.
    enum Kind: Equatable, Sendable {
        case window
        case windowGroup
        case utilityWindow
    }

    var id: String
    var kind: Kind
    var title: Text?

    /// The environment of the scene, with the keys its modifiers wrote.
    var environment: EnvironmentValues

    /// The size the scene asked for, in points, or `nil`.
    var defaultSize: Size3D? { environment.windowDefaultSize }

    /// Makes the content of one window, in `environment`. The template is called once for every window the entry opens.
    var makeRoot: @MainActor (EnvironmentValues) -> any WindowContent & ViewRendererHost
}

@MainActor
extension SceneEntry {
    /// The entry of a scene whose content is `content`.
    static func make(
        id: String,
        kind: Kind,
        title: Text?,
        content: some View,
        environment: EnvironmentValues,
    ) -> SceneEntry {
        SceneEntry(id: id, kind: kind, title: title, environment: environment) { environment in
            _HostingView(
                rootView: content,
                frame: Rect3D(origin: .zero, size: WindowConfiguration.fallbackSize),
                environment: environment,
            )
        }
    }
}

@MainActor
extension SceneEntry {
    /// The entry of a scene that makes new content for every window it opens (`WindowGroup`).
    static func make(
        id: String,
        kind: Kind,
        title: Text?,
        makeContent: @escaping () -> some View,
        environment: EnvironmentValues,
    ) -> SceneEntry {
        SceneEntry(id: id, kind: kind, title: title, environment: environment) { environment in
            _HostingView(
                rootView: makeContent(),
                frame: Rect3D(origin: .zero, size: WindowConfiguration.fallbackSize),
                environment: environment,
            )
        }
    }
}
