//
// Windowing+GLFW+System.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@preconcurrency import OpenGLFW
import OpenSpatial
import Synchronization

// This is the only file that imports OpenGLFW (ADR 0002, sections 5.3 and 20.5). `Int32`, `Float` and
// `GLFW_TRUE` are born and die here. The `OpenGLAD` import goes away with the graphics-context members.

/// The last message from the GLFW error callback. The callback is a C function with no context, so this is process-wide.
private enum ErrorLog {
  static let message = Mutex<String?>(nil)
}

extension Windowing.GLFW {

  /// The real window system: GLFW.
  @MainActor
  final class System: WindowSystem {

    /// The GLFW window of every handle.
    private var pointers: [Int: OpaquePointer] = [:]
    private var handles: [OpaquePointer: WindowHandle] = [:]
    private var sinks: [Int: any WindowEventSink] = [:]
    /// The last cursor position of each window, in screen coordinates: button, scroll and drop events carry none.
    private var cursorPositions: [Int: Point3D] = [:]
    private var cursors: [CursorStyle: OpaquePointer] = [:]
    private var nextID = 1

    init() {}

    // MARK: Life cycle

    func initialize() -> Bool {
      ErrorLog.message.withLock { $0 = nil }
      glfwSetErrorCallback { code, description in
        let text = description.map { String(cString: $0) } ?? "GLFW error \(code)"
        ErrorLog.message.withLock { $0 = text }
      }
      return glfwInit() == GLFW_TRUE
    }

    func terminate() {
      for cursor in cursors.values { glfwDestroyCursor(cursor) }
      cursors = [:]
      glfwTerminate()
    }

    var lastErrorMessage: String? {
      ErrorLog.message.withLock { $0 }
    }

    // MARK: Windows

    /// The window hints for `request`, in the order they are applied: OpenGL 3.3 core, forward-compatible.
    static func hints(for request: WindowRequest) -> [(hint: Int, value: Int)] {
      func flag(_ value: Bool) -> Int { value ? Int(GLFW_TRUE) : Int(GLFW_FALSE) }
      return [
        (Int(GLFW_CONTEXT_VERSION_MAJOR), 3),
        (Int(GLFW_CONTEXT_VERSION_MINOR), 3),
        (Int(GLFW_OPENGL_PROFILE), Int(GLFW_OPENGL_CORE_PROFILE)),
        (Int(GLFW_OPENGL_FORWARD_COMPAT), Int(GLFW_TRUE)),
        (Int(GLFW_STENCIL_BITS), request.stencilBits),
        (Int(GLFW_SAMPLES), request.samples),
        (Int(GLFW_SRGB_CAPABLE), flag(request.sRGB)),
        (Int(GLFW_VISIBLE), flag(request.isVisible)),
        (Int(GLFW_DECORATED), flag(request.isDecorated)),
        (Int(GLFW_RESIZABLE), flag(request.isResizable)),
        (Int(GLFW_FLOATING), flag(request.isFloating)),
        (Int(GLFW_TRANSPARENT_FRAMEBUFFER), flag(request.isTransparent)),
      ]
    }

    func createWindow(_ request: WindowRequest) -> WindowHandle? {
      glfwDefaultWindowHints()
      for (hint, value) in Self.hints(for: request) {
        glfwWindowHint(Int32(hint), Int32(value))
      }
      guard
        let pointer = glfwCreateWindow(
          Int32(request.width), Int32(request.height), request.title, nil, nil)
      else {
        return nil
      }
      let handle = WindowHandle(id: nextID)
      nextID += 1
      pointers[handle.id] = pointer
      handles[pointer] = handle
      if let x = request.x, let y = request.y {
        glfwSetWindowPos(pointer, Int32(x), Int32(y))
      }
      installCallbacks(on: pointer)
      return handle
    }

    func destroyWindow(_ window: WindowHandle) {
      guard let pointer = pointers[window.id] else { return }
      sinks[window.id] = nil
      cursorPositions[window.id] = nil
      pointers[window.id] = nil
      handles[pointer] = nil
      glfwDestroyWindow(pointer)
    }

    func setTitle(_ title: String, of window: WindowHandle) {
      guard let pointer = pointers[window.id] else { return }
      glfwSetWindowTitle(pointer, title)
    }

    func setPosition(_ x: Int, _ y: Int, of window: WindowHandle) {
      guard let pointer = pointers[window.id] else { return }
      glfwSetWindowPos(pointer, Int32(x), Int32(y))
    }

    func setSize(_ width: Int, _ height: Int, of window: WindowHandle) {
      guard let pointer = pointers[window.id] else { return }
      glfwSetWindowSize(pointer, Int32(width), Int32(height))
    }

    func setSizeLimits(
      min: (width: Int, height: Int)?, max: (width: Int, height: Int)?, of window: WindowHandle
    ) {
      guard let pointer = pointers[window.id] else { return }
      let dontCare = Int32(GLFW_DONT_CARE)
      glfwSetWindowSizeLimits(
        pointer,
        min.map { Int32($0.width) } ?? dontCare, min.map { Int32($0.height) } ?? dontCare,
        max.map { Int32($0.width) } ?? dontCare, max.map { Int32($0.height) } ?? dontCare
      )
    }

    func setAttribute(_ attribute: WindowAttribute, _ value: Bool, of window: WindowHandle) {
      guard let pointer = pointers[window.id] else { return }
      let flag = value ? GLFW_TRUE : GLFW_FALSE
      switch attribute {
      case .visible: value ? glfwShowWindow(pointer) : glfwHideWindow(pointer)
      case .decorated: glfwSetWindowAttrib(pointer, GLFW_DECORATED, flag)
      case .resizable: glfwSetWindowAttrib(pointer, GLFW_RESIZABLE, flag)
      case .floating: glfwSetWindowAttrib(pointer, GLFW_FLOATING, flag)
      case .maximized: value ? glfwMaximizeWindow(pointer) : glfwRestoreWindow(pointer)
      case .miniaturized: value ? glfwIconifyWindow(pointer) : glfwRestoreWindow(pointer)
      case .focused: if value { glfwFocusWindow(pointer) }
      }
    }

    func setCursor(_ style: CursorStyle, of window: WindowHandle) {
      guard let pointer = pointers[window.id] else { return }
      if cursors[style] == nil {
        let shape: Int32 =
          switch style {
          case .arrow: GLFW_ARROW_CURSOR
          case .iBeam: GLFW_IBEAM_CURSOR
          case .crosshair: GLFW_CROSSHAIR_CURSOR
          case .pointingHand: GLFW_POINTING_HAND_CURSOR
          case .resizeHorizontal: GLFW_RESIZE_EW_CURSOR
          case .resizeVertical: GLFW_RESIZE_NS_CURSOR
          case .notAllowed: GLFW_NOT_ALLOWED_CURSOR
          }
        cursors[style] = glfwCreateStandardCursor(shape)
      }
      glfwSetCursor(pointer, cursors[style])
    }

    func geometry(of window: WindowHandle) -> WindowGeometry {
      guard let pointer = pointers[window.id] else { return WindowGeometry() }
      var x: Int32 = 0
      var y: Int32 = 0
      var width: Int32 = 0
      var height: Int32 = 0
      var framebufferWidth: Int32 = 0
      var framebufferHeight: Int32 = 0
      var scaleX: Float = 1
      var scaleY: Float = 1
      glfwGetWindowPos(pointer, &x, &y)
      glfwGetWindowSize(pointer, &width, &height)
      glfwGetFramebufferSize(pointer, &framebufferWidth, &framebufferHeight)
      glfwGetWindowContentScale(pointer, &scaleX, &scaleY)
      func attribute(_ name: Int32) -> Bool { glfwGetWindowAttrib(pointer, name) == GLFW_TRUE }
      return WindowGeometry(
        x: Int(x), y: Int(y), width: Int(width), height: Int(height),
        framebufferWidth: Int(framebufferWidth), framebufferHeight: Int(framebufferHeight),
        contentScale: scaleX > 0 ? Double(scaleX) : 1,
        screenCoordinatesPerPoint: WindowScale.screenCoordinatesPerPoint(
          contentScale: Double(scaleX)),
        isVisible: attribute(GLFW_VISIBLE),
        isDecorated: attribute(GLFW_DECORATED),
        isResizable: attribute(GLFW_RESIZABLE),
        isFloating: attribute(GLFW_FLOATING),
        isMaximized: attribute(GLFW_MAXIMIZED),
        isMiniaturized: attribute(GLFW_ICONIFIED),
        isFocused: attribute(GLFW_FOCUSED)
      )
    }

    func shouldClose(_ window: WindowHandle) -> Bool {
      guard let pointer = pointers[window.id] else { return true }
      return glfwWindowShouldClose(pointer) == GLFW_TRUE
    }

    func setShouldClose(_ value: Bool, of window: WindowHandle) {
      guard let pointer = pointers[window.id] else { return }
      glfwSetWindowShouldClose(pointer, value ? GLFW_TRUE : GLFW_FALSE)
    }

    // MARK: Graphics context (transitional)

    func currentContext() -> WindowHandle? {
      glfwGetCurrentContext().flatMap { handles[$0] }
    }

    func makeContextCurrent(_ window: WindowHandle?) {
      glfwMakeContextCurrent(window.flatMap { pointers[$0.id] })
    }

    func swapBuffers(of window: WindowHandle) {
      guard let pointer = pointers[window.id] else { return }
      glfwSwapBuffers(pointer)
    }

    func setSwapInterval(_ interval: Int) {
      glfwSwapInterval(Int32(interval))
    }

    // MARK: Monitors

    func displays() -> [DisplayInfo] {
      var count: Int32 = 0
      guard let monitors = glfwGetMonitors(&count) else { return [] }
      let primary = glfwGetPrimaryMonitor()
      return (0..<Int(count)).compactMap { index in
        guard let monitor = monitors[index], let mode = glfwGetVideoMode(monitor) else {
          return nil
        }
        var x: Int32 = 0
        var y: Int32 = 0
        var workX: Int32 = 0
        var workY: Int32 = 0
        var workWidth: Int32 = 0
        var workHeight: Int32 = 0
        var scaleX: Float = 1
        var scaleY: Float = 1
        glfwGetMonitorPos(monitor, &x, &y)
        glfwGetMonitorWorkarea(monitor, &workX, &workY, &workWidth, &workHeight)
        glfwGetMonitorContentScale(monitor, &scaleX, &scaleY)
        return DisplayInfo(
          id: index,
          name: glfwGetMonitorName(monitor).map { String(cString: $0) } ?? "Unknown Monitor",
          x: Int(x), y: Int(y), width: Int(mode.pointee.width), height: Int(mode.pointee.height),
          workAreaX: Int(workX), workAreaY: Int(workY), workAreaWidth: Int(workWidth),
          workAreaHeight: Int(workHeight),
          contentScale: scaleX > 0 ? Double(scaleX) : 1,
          screenCoordinatesPerPoint: WindowScale.screenCoordinatesPerPoint(
            contentScale: Double(scaleX)),
          isPrimary: monitor == primary
        )
      }
    }

    // MARK: Event loop

    func waitEvents(timeout: Double?) {
      if let timeout {
        glfwWaitEventsTimeout(Swift.max(timeout, 0))
      } else {
        glfwWaitEvents()
      }
    }

    nonisolated func postEmptyEvent() {
      glfwPostEmptyEvent()
    }

    func setEventSink(_ sink: (any WindowEventSink)?, for window: WindowHandle) {
      sinks[window.id] = sink
    }

    // MARK: Callbacks

    /// Reports a state change of the window at `pointer` to its sink.
    fileprivate func dispatch(_ event: WindowStateEvent, from pointer: OpaquePointer) {
      guard let handle = handles[pointer], let sink = sinks[handle.id] else { return }
      sink.window(handle, didChange: event)
    }

    /// Reports an input event of the window at `pointer` to its sink.
    fileprivate func dispatch(_ event: InputEvent, from pointer: OpaquePointer) {
      guard let handle = handles[pointer], let sink = sinks[handle.id] else { return }
      sink.window(handle, didReceive: event)
    }

    fileprivate func cursor(of pointer: OpaquePointer) -> Point3D {
      handles[pointer].flatMap { cursorPositions[$0.id] } ?? .zero
    }

    fileprivate func setCursor(_ location: Point3D, of pointer: OpaquePointer) {
      if let handle = handles[pointer] { cursorPositions[handle.id] = location }
    }

    /// The modifier keys of a GLFW `mods` bit set.
    package static func modifiers(glfwMods mods: Int32) -> EventModifiers {
      var result: EventModifiers = []
      if mods & GLFW_MOD_SHIFT != 0 { result.insert(.shift) }
      if mods & GLFW_MOD_CONTROL != 0 { result.insert(.control) }
      if mods & GLFW_MOD_ALT != 0 { result.insert(.option) }
      if mods & GLFW_MOD_SUPER != 0 { result.insert(.command) }
      if mods & GLFW_MOD_CAPS_LOCK != 0 { result.insert(.capsLock) }
      if mods & GLFW_MOD_NUM_LOCK != 0 { result.insert(.numericPad) }
      return result
    }

    /// The modifier keys held now: GLFW passes none to the cursor, scroll and character callbacks.
    fileprivate static func heldModifiers(_ pointer: OpaquePointer) -> EventModifiers {
      func down(_ left: Int32, _ right: Int32) -> Bool {
        glfwGetKey(pointer, left) == GLFW_PRESS || glfwGetKey(pointer, right) == GLFW_PRESS
      }
      var result: EventModifiers = []
      if down(GLFW_KEY_LEFT_SHIFT, GLFW_KEY_RIGHT_SHIFT) { result.insert(.shift) }
      if down(GLFW_KEY_LEFT_CONTROL, GLFW_KEY_RIGHT_CONTROL) { result.insert(.control) }
      if down(GLFW_KEY_LEFT_ALT, GLFW_KEY_RIGHT_ALT) { result.insert(.option) }
      if down(GLFW_KEY_LEFT_SUPER, GLFW_KEY_RIGHT_SUPER) { result.insert(.command) }
      return result
    }

    /// The system that owns the window, from the user pointer set at creation.
    fileprivate static func system(of pointer: OpaquePointer?) -> System? {
      guard let pointer, let user = glfwGetWindowUserPointer(pointer) else { return nil }
      return Unmanaged<System>.fromOpaque(user).takeUnretainedValue()
    }

    private func installCallbacks(on pointer: OpaquePointer) {
      glfwSetWindowUserPointer(pointer, Unmanaged.passUnretained(self).toOpaque())
      glfwSetWindowCloseCallback(pointer) { pointer in
        MainActor.assumeIsolated {
          System.system(of: pointer)?.dispatch(.closeRequested, from: pointer!)
        }
      }
      glfwSetWindowSizeCallback(pointer) { pointer, width, height in
        MainActor.assumeIsolated {
          System.system(of: pointer)?.dispatch(
            .resized(width: Int(width), height: Int(height)), from: pointer!)
        }
      }
      glfwSetFramebufferSizeCallback(pointer) { pointer, width, height in
        MainActor.assumeIsolated {
          System.system(of: pointer)?.dispatch(
            .framebufferResized(width: Int(width), height: Int(height)), from: pointer!)
        }
      }
      glfwSetWindowContentScaleCallback(pointer) { pointer, xScale, _ in
        MainActor.assumeIsolated {
          System.system(of: pointer)?.dispatch(.contentScaleChanged(Double(xScale)), from: pointer!)
        }
      }
      glfwSetWindowPosCallback(pointer) { pointer, x, y in
        MainActor.assumeIsolated {
          System.system(of: pointer)?.dispatch(.moved(x: Int(x), y: Int(y)), from: pointer!)
        }
      }
      glfwSetWindowIconifyCallback(pointer) { pointer, iconified in
        MainActor.assumeIsolated {
          System.system(of: pointer)?.dispatch(
            .miniaturizedChanged(iconified == GLFW_TRUE), from: pointer!)
        }
      }
      glfwSetWindowMaximizeCallback(pointer) { pointer, maximized in
        MainActor.assumeIsolated {
          System.system(of: pointer)?.dispatch(
            .maximizedChanged(maximized == GLFW_TRUE), from: pointer!)
        }
      }
      glfwSetWindowFocusCallback(pointer) { pointer, focused in
        MainActor.assumeIsolated {
          System.system(of: pointer)?.dispatch(.focusChanged(focused == GLFW_TRUE), from: pointer!)
        }
      }
      glfwSetWindowRefreshCallback(pointer) { pointer in
        MainActor.assumeIsolated {
          System.system(of: pointer)?.dispatch(.refreshRequested, from: pointer!)
        }
      }
      installInputCallbacks(on: pointer)
    }

    /// The input channel: locations are in screen coordinates, the window converts them to points.
    private func installInputCallbacks(on pointer: OpaquePointer) {
      glfwSetCursorPosCallback(pointer) { pointer, x, y in
        MainActor.assumeIsolated {
          guard let system = System.system(of: pointer), let pointer else { return }
          let location = Point3D(x: x, y: y)
          system.setCursor(location, of: pointer)
          system.dispatch(
            .pointerMoved(
              location: location, time: glfwGetTime(), modifiers: System.heldModifiers(pointer)),
            from: pointer)
        }
      }
      glfwSetCursorEnterCallback(pointer) { pointer, entered in
        MainActor.assumeIsolated {
          guard let system = System.system(of: pointer), let pointer else { return }
          system.dispatch(
            .pointerEntered(
              entered == GLFW_TRUE, location: system.cursor(of: pointer), time: glfwGetTime()),
            from: pointer)
        }
      }
      glfwSetMouseButtonCallback(pointer) { pointer, button, action, mods in
        MainActor.assumeIsolated {
          guard let system = System.system(of: pointer), let pointer else { return }
          let phase: InputEvent.ButtonPhase = action == GLFW_RELEASE ? .released : .pressed
          system.dispatch(
            .pointerButton(
              button: Int(button), phase: phase, location: system.cursor(of: pointer),
              time: glfwGetTime(), modifiers: System.modifiers(glfwMods: mods)),
            from: pointer
          )
        }
      }
      glfwSetScrollCallback(pointer) { pointer, dx, dy in
        MainActor.assumeIsolated {
          guard let system = System.system(of: pointer), let pointer else { return }
          system.dispatch(
            .scroll(
              deltaX: dx, deltaY: dy, location: system.cursor(of: pointer), time: glfwGetTime(),
              modifiers: System.heldModifiers(pointer)),
            from: pointer
          )
        }
      }
      glfwSetKeyCallback(pointer) { pointer, key, scanCode, action, mods in
        MainActor.assumeIsolated {
          guard let system = System.system(of: pointer), let pointer else { return }
          let phase: InputEvent.ButtonPhase = action == GLFW_RELEASE ? .released : .pressed
          system.dispatch(
            .key(
              code: Int(key), scanCode: Int(scanCode), phase: phase,
              isRepeat: action == GLFW_REPEAT, time: glfwGetTime(),
              modifiers: System.modifiers(glfwMods: mods)),
            from: pointer
          )
        }
      }
      glfwSetCharCallback(pointer) { pointer, codepoint in
        MainActor.assumeIsolated {
          guard let system = System.system(of: pointer), let pointer,
            let scalar = Unicode.Scalar(codepoint)
          else { return }
          system.dispatch(.text(String(Character(scalar)), time: glfwGetTime()), from: pointer)
        }
      }
      glfwSetDropCallback(pointer) { pointer, count, paths in
        MainActor.assumeIsolated {
          guard let system = System.system(of: pointer), let pointer, let paths else { return }
          let list = (0..<Int(count)).compactMap { paths[$0].map { String(cString: $0) } }
          system.dispatch(
            .drop(paths: list, location: system.cursor(of: pointer), time: glfwGetTime()),
            from: pointer)
        }
      }
    }
  }
}
