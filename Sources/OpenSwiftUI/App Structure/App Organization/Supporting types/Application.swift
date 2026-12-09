//
// App.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Jan 6, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT 

import Foundation

/// An object that manages an app's main event loop and resources used by all of that app's objects.
@MainActor 
final class Application {

    // MARK: - Getting the shared app object

    /// Accessing the shared application
    @MainActor static let shared = Application()

    /// The scene graph of the running app.
    ///
    /// The application keeps it alive for as long as it runs, because the graph
    /// and the scene outputs are only referenced from here once `run(_:)` returns
    /// control to the event loop.
    private(set) var sceneGraph: AppSceneGraph?

    /// The frame loop. Windows added to it are redrawn when they ask for it, until the last one closes.
    let windowLoop: WindowLoopCoordinator

    /// Creates the windows of the scenes. GLFW windows by default; tests replace it.
    var windowDriver: any SceneWindowDriver

    init(windowLoop: WindowLoopCoordinator = WindowLoopCoordinator(), windowDriver: any SceneWindowDriver = GLFWSceneWindowDriver()) {
        self.windowLoop = windowLoop
        self.windowDriver = windowDriver
    }


    /// Processes the Foundation RunLoop.
    private func runLoop() {
        var time: Date?
        repeat {
            // Execute Foundation.RunLoop once and determine the next time the timer
            // fires. At this point handle all Foundation.RunLoop timers, sources and
            // Dispatch.DispatchQueue.main tasks
            time = RunLoop.main.limitDate(forMode: .default)
            
            // If Foundation.RunLoop doesn't contain any timers or the timers should
            // not be running right now, we interrupt the current loop or otherwise
            // continue to the next iteration.
        } while (time?.timeIntervalSinceNow ?? -1) <= 0
    }

    /// Takes ownership of the app's scene graph and runs the application.
    ///
    /// Opens the windows of the scene graph and runs the frame loop until the last one closes.
    ///
    /// - Parameter sceneGraph: The scene graph built from the app's `body`.
    func run(_ sceneGraph: AppSceneGraph) {
        self.sceneGraph = sceneGraph
        sceneGraph.openWindows(using: windowDriver, in: windowLoop)
        run()
    }

    /// Runs the frame loop: sleeps until an event arrives, then renders every host that needs a frame.
    /// Returns when the last window has closed. Without a window it returns at once.
    func run() {
        windowLoop.run()
    }
}