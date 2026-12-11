# Scenes
Declare the user interface groupings that make up the parts of your app.
# Overview

A scene represents a part of your app’s user interface that has a life cycle that the system manages. An [App](../App%20Organization/Creating%20an%20app/App.swift) instance presents the scenes it contains, while each [Scene](./Creating%20scenes/Scene.swift) acts as the root element of a [View](../../Views/View%20Fundamentals/Creating%20a%20view/View.swift) hierarchy.

The system presents scenes in different ways depending on the type of scene, the platform, and the context. A scene might fill the entire display, part of the display, a window, a tab in a window, or something else. In some cases, your app might also be able to display more than one instance of the scene at a time, like when a user simultaneously opens multiple windows based on a single [WindowGroup]() declaration in your app. For more information about the primary built-in scene types, see [Windows]() and [Documents]().

You configure scenes using modifiers, similar to how you configure views. For example, you can adjust the appearance of the window that contains a scene — if the scene happens to appear in a window — using the [windowStyle(_:)]() modifier. Similarly, you can add menu commands that become available when the scene is in the foreground on certain platforms using the [commands(content:)]() modifier.
