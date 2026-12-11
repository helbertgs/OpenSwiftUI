//
// Windowing+GLFW+Platform.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

extension Windowing.GLFW {

  /// Counts the owners of the window system, creates windows with the retry policy, selects contexts and tears windows down.
  ///
  /// Every window and every test context goes through this type, so the system starts for the first owner and
  /// stops when the last owner releases. It absorbs what used to be `GLFWPlatform`, `GLFWContextSelector` and
  /// `GLFWWindowTeardown`.
  @MainActor
  final class Platform {

    /// A failure while starting the system, creating a window or selecting a context.
    enum Error: Swift.Error, Equatable, Sendable {
      /// The system did not start. The text is its last error message.
      case initFailed(String)
      /// The system could not create the window. The text is its last error message.
      case windowCreationFailed(String)
      /// The window's context is still not current after asking the system to switch to it.
      case selectionFailed
    }

    /// The instance shared by every window in the process.
    static let shared = Platform(system: System())

    /// The window system this platform drives.
    let system: any WindowSystem

    /// How many owners hold the system started.
    private(set) var ownerCount = 0

    /// How many times a context was switched.
    private(set) var switchCount = 0

    init(system: any WindowSystem) {
      self.system = system
    }

    /// The message of the last error the system reported, if any.
    var lastErrorMessage: String? {
      system.lastErrorMessage
    }

    // MARK: Ownership

    /// Takes one ownership of the system. The first call starts it.
    func acquire() throws(Error) {
      if ownerCount == 0, !system.initialize() {
        throw .initFailed(system.lastErrorMessage ?? "initialize failed")
      }
      ownerCount += 1
    }

    /// Gives one ownership back. The last release terminates the system.
    func release() {
      guard ownerCount > 0 else { return }
      ownerCount -= 1
      if ownerCount == 0 {
        system.terminate()
      }
    }

    // MARK: Windows

    /// Creates a window as requested.
    ///
    /// If the system cannot create a window that asks for multisampling, it retries once with none.
    /// The system must already be acquired.
    func createWindow(_ request: WindowRequest) throws(Error) -> WindowHandle {
      if let window = system.createWindow(request) {
        return window
      }
      if request.samples > 0 {
        var fallback = request
        fallback.samples = 0
        if let window = system.createWindow(fallback) {
          return window
        }
      }
      throw .windowCreationFailed(system.lastErrorMessage ?? "createWindow failed")
    }

    // MARK: Contexts

    /// Makes `window`'s context current. Loading the graphics functions is the renderer's job.
    func makeCurrent(_ window: WindowHandle) {
      system.makeContextCurrent(window)
    }

    /// The window whose context is current.
    var current: WindowHandle? {
      system.currentContext()
    }

    /// Makes the context of `window` current, unless it already is.
    ///
    /// Switching is cheap on most drivers but forces a flush on some, so a frame loop that renders one window
    /// after another asks first.
    func select(_ window: WindowHandle) throws(Error) {
      guard system.currentContext() != window else { return }
      system.makeContextCurrent(window)
      switchCount += 1
      guard system.currentContext() == window else { throw .selectionFailed }
    }

    // MARK: Teardown

    /// Deletes `resources`, then destroys `window`.
    ///
    /// GL objects belong to the context of the window, so they are deleted while that context is current and
    /// before the window is destroyed: shaders, textures, FBOs, batches. The context that was current before is
    /// made current again, unless it was the window's own. When the window's context cannot be made current the
    /// resources are skipped (deleting them in another context would delete the wrong objects); the window is
    /// destroyed either way.
    ///
    /// - Returns: `true` when the resources were deleted explicitly.
    @discardableResult
    func destroy(_ window: WindowHandle, resources: [any Rendering.OpenGL.WindowResources]) -> Bool {
      let previous = system.currentContext()
      var deleted = false
      do throws(Error) {
        try select(window)
        resources.forEach { $0.invalidateShaders() }
        resources.forEach { $0.deleteTextures() }
        resources.forEach { $0.deleteFramebuffers() }
        resources.forEach { $0.deleteBatches() }
        deleted = true
      } catch {
        deleted = false
      }
      system.destroyWindow(window)
      if let previous, previous != window {
        system.makeContextCurrent(previous)
      }
      return deleted
    }
  }
}
