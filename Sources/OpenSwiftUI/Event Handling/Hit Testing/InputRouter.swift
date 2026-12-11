//
// InputRouter.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import OpenSpatial

/// Routes the input of a window to the targets of its ``HitTestTree`` and keeps what a gesture needs between events:
/// which target a button went down on, how many times it was tapped, and which targets the pointer is over.
@MainActor
final class InputRouter {
    /// Seconds between two taps that still count as one multiple tap (ADR 0003, Q-30).
    static let multipleTapInterval = 0.3

    /// The clock deadlines are measured on, in seconds. Tests replace it.
    var clock: () -> Double = { ProcessInfo.processInfo.systemUptime }

    private struct EntryKey: Hashable {
        var node: HitTestID
        var index: Int
    }

    /// A gesture that takes part in the press that is under way.
    private struct Candidate {
        var key: EntryKey
        var entry: GestureEntry
        var node: HitTestNode
        var failed = false
    }

    private var stores: [EntryKey: GestureStore] = [:]
    private var session: [Candidate] = []
    private var claimed: EntryKey?
    private var lastLocation = Point3D.zero
    private var lastTime = 0.0

    private var focusedID: HitTestID?
    private var boundFocus: [HitTestID: Bool] = [:]
    private var scrollIdleAt: Double?
    private var scrollingPhaseHandler: (@MainActor (ScrollPhase, ScrollPhase) -> Void)?

    /// Seconds without a wheel event after which a scroll counts as over (ADR 0003, section 7).
    static let scrollIdleInterval = 0.15
    /// How many points a wheel notch scrolls: 3 lines of 17 points (ADR 0003, section 7).
    static let pointsPerWheelNotch = 51.0

    /// The id of the target that has the keyboard focus.
    var focused: HitTestID? { focusedID }

    private var hovering: [HitTestID: @MainActor (Bool) -> Void] = [:]
    private var pressedTargets: Set<HitTestID> = []
    private var tapCounts: [HitTestID: (count: Int, time: Double)] = [:]

    /// Handles one event against the tree as it is now.
    func handle(_ event: InputEvent, tree: HitTestTree) {
        switch event {
        case let .pointerMoved(location, time, _):
            updateHover(at: location, tree: tree)
            if !session.isEmpty { dispatch(.move, at: location, time: time) }
        case let .pointerEntered(entered, location, _):
            if entered { updateHover(at: location, tree: tree) } else { leaveAll() }
        case let .pointerButton(button, phase, location, time, _) where button == 0:
            let chain = tree.targets(at: location)
            switch phase {
            case .pressed:
                pressedTargets = Set(chain.filter { !$0.handlers.taps.isEmpty }.map(\.id))
                syncFocus(tree: tree)
                setFocus(chain.first { $0.handlers.focus != nil }?.id, tree: tree)
                begin(chain: chain, at: location, time: time)
            case .released:
                dispatch(.up, at: location, time: time)
                let wasClaimed = claimed != nil
                session = []
                claimed = nil
                if !wasClaimed { tap(chain: chain, time: time) }
                pressedTargets = []
            }
        case let .key(code, _, phase, isRepeat, _, modifiers):
            key(code: code, phase: phase, isRepeat: isRepeat, modifiers: modifiers, tree: tree)
        case let .scroll(dx, dy, location, _, _):
            scroll(dx: dx, dy: dy, at: location, tree: tree)
        default:
            break
        }
    }

    /// Fires the tap handlers of the deepest target that the button went down on and came up on.
    private func tap(chain: [HitTestNode], time: Double) {
        guard
            let node = chain.first(where: { !$0.handlers.taps.isEmpty && pressedTargets.contains($0.id) })
        else { return }
        let previous = tapCounts[node.id]
        var count = 1
        if let previous, time - previous.time <= Self.multipleTapInterval { count = previous.count + 1 }
        let largest = node.handlers.taps.map(\.count).max() ?? 1
        if count > largest { count = 1 }
        tapCounts[node.id] = (count, time)
        for handler in node.handlers.taps where handler.count == count { handler.action() }
    }

    private func updateHover(at location: Point3D, tree: HitTestTree) {
        var now: [HitTestID: @MainActor (Bool) -> Void] = [:]
        for node in tree.targets(at: location) {
            if let hover = node.handlers.hover { now[node.id] = hover }
        }
        for (id, hover) in hovering where now[id] == nil { hover(false) }
        let before = hovering
        hovering = now
        for (id, hover) in now where before[id] == nil { hover(true) }
    }

    private func leaveAll() {
        let before = hovering
        hovering = [:]
        for hover in before.values { hover(false) }
    }

    // MARK: Gestures

    /// Seconds until a gesture asks to be run again: `0` when it is due, `nil` when none waits.
    var secondsUntilDeadline: Double? {
        var next: Double?
        for candidate in session where !candidate.failed {
            guard let store = stores[candidate.key], let deadline = candidate.entry.deadline(store) else { continue }
            next = min(next ?? deadline, deadline)
        }
        if let scrollIdleAt { next = min(next ?? scrollIdleAt, scrollIdleAt) }
        return next.map { max($0 - clock(), 0) }
    }

    /// Lets the gestures that wait for a time know that it has passed.
    func tick() {
        if let idleAt = scrollIdleAt, clock() >= idleAt { endScroll() }
        guard !session.isEmpty else { return }
        dispatch(.tick, at: lastLocation, time: lastTime)
    }

    /// The candidates for a press, in the order they are asked (ADR 0003, section 3.4): high priority from the root to the deepest,
    /// then the normal ones from the deepest to the root. Simultaneous gestures are asked along the way and never claim.
    private func begin(chain: [HitTestNode], at location: Point3D, time: Double) {
        var candidates: [Candidate] = []
        // `chain` runs from the deepest target to the root.
        for node in chain {
            for (index, entry) in node.handlers.gestures.enumerated() {
                candidates.append(Candidate(key: EntryKey(node: node.id, index: index), entry: entry, node: node))
            }
        }
        // Masks: a mask without `.subviews` shuts out the gestures of the views under it. Drop what an ancestor's mask excludes, and the entry itself when its own mask excludes `.gesture`.
        var kept: [Candidate] = []
        for (position, candidate) in candidates.enumerated() {
            var allowed = candidate.entry.mask.contains(.gesture)
            for other in candidates[(position + 1)...] where other.node.id != candidate.node.id {
                if !other.entry.mask.contains(.subviews) { allowed = false }
            }
            if allowed { kept.append(candidate) }
        }
        let high = kept.filter { $0.entry.priority == .high }.reversed()
        let rest = kept.filter { $0.entry.priority != .high }
        session = Array(high) + rest
        claimed = nil
        for candidate in session {
            let store = stores[candidate.key] ?? GestureStore()
            stores[candidate.key] = store
            candidate.entry.reset(store)
        }
        dispatch(.down, at: location, time: time)
    }

    private func dispatch(_ kind: GestureEvent.Kind, at location: Point3D, time: Double) {
        lastLocation = location
        lastTime = time
        let now = clock()
        for index in session.indices where !session[index].failed {
            let candidate = session[index]
            let isSimultaneous = candidate.entry.priority == .simultaneous
            if !isSimultaneous, let claimed, claimed != candidate.key { continue }
            guard let store = stores[candidate.key] else { continue }
            let origin = candidate.node.frame.origin
            let event = GestureEvent(
                kind: kind,
                location: Point3D(x: location.x - origin.x, y: location.y - origin.y, z: location.z),
                time: time, now: now, isInside: candidate.node.contains(location),
            )
            switch candidate.entry.run(event, store) {
            case .failed:
                session[index].failed = true
            case .active, .ended:
                if !isSimultaneous, claimed == nil { claimed = candidate.key }
            case .possible, .pending:
                break
            }
        }
        guard let claimed else { return }
        for index in session.indices where !session[index].failed {
            let candidate = session[index]
            guard candidate.entry.priority != .simultaneous, candidate.key != claimed, let store = stores[candidate.key] else { continue }
            let event = GestureEvent(kind: .cancel, location: .zero, time: time, now: now, isInside: false)
            _ = candidate.entry.run(event, store)
            session[index].failed = true
        }
    }

    // MARK: Focus and keys

    /// Takes in what the views changed in their `FocusState`s since the last event.
    private func syncFocus(tree: HitTestTree) {
        let targets = tree.root?.focusTargets() ?? []
        if let focusedID, !targets.contains(where: { $0.id == focusedID }) { self.focusedID = nil }
        for node in targets {
            guard let binding = node.handlers.focus?.binding else { continue }
            let wanted = binding.get()
            guard wanted != (boundFocus[node.id] ?? false) else { continue }
            boundFocus[node.id] = wanted
            if wanted {
                setFocus(node.id, tree: tree, notifying: false)
            } else if focusedID == node.id {
                focusedID = nil
            }
        }
    }

    /// Moves the focus to the target `id` (or to none) and tells the bindings of both.
    private func setFocus(_ id: HitTestID?, tree: HitTestTree, notifying: Bool = true) {
        guard id != focusedID else { return }
        let targets = tree.root?.focusTargets() ?? []
        let old = focusedID
        focusedID = id
        for node in targets {
            guard let binding = node.handlers.focus?.binding else { continue }
            if node.id == old, boundFocus[node.id] == true {
                boundFocus[node.id] = false
                binding.set(false)
            }
            if node.id == id, notifying || boundFocus[node.id] != true {
                boundFocus[node.id] = true
                if notifying { binding.set(true) }
            }
        }
    }

    private func moveFocus(forward: Bool, tree: HitTestTree) {
        let targets = tree.root?.focusTargets() ?? []
        guard !targets.isEmpty else { return }
        let current = targets.firstIndex { $0.id == focusedID }
        let next: Int = switch (current, forward) {
        case let (index?, true): (index + 1) % targets.count
        case let (index?, false): (index - 1 + targets.count) % targets.count
        case (nil, true): 0
        case (nil, false): targets.count - 1
        }
        setFocus(targets[next].id, tree: tree)
    }

    /// Gives a key to the focused target and its ancestors, then to the defaults: submit on Return, Tab to move the focus.
    private func key(code: Int, phase: InputEvent.ButtonPhase, isRepeat: Bool, modifiers: EventModifiers, tree: HitTestTree) {
        syncFocus(tree: tree)
        guard let equivalent = KeyEquivalent(glfwKey: code) else { return }
        let phases: KeyPress.Phases = phase == .released ? .up : (isRepeat ? .repeat : .down)
        var characters = String(equivalent.character)
        if modifiers.contains(.shift) { characters = characters.uppercased() }
        let press = KeyPress(phase: phases, key: equivalent, characters: characters, modifiers: modifiers)
        if let focusedID, let path = tree.root?.path(to: focusedID) {
            for node in path {
                for handler in node.handlers.keyPresses where handler.accepts(press) {
                    if handler.action(press) == .handled { return }
                }
            }
            if equivalent == .return, phases != .up, let submit = path.compactMap(\.handlers.submit).first {
                submit()
                return
            }
        }
        if equivalent == .tab, phases != .up { moveFocus(forward: !modifiers.contains(.shift), tree: tree) }
    }

    // MARK: Scrolling

    /// Gives the wheel to the deepest scrollable target under the pointer that can still move that way.
    private func scroll(dx: Double, dy: Double, at location: Point3D, tree: HitTestTree) {
        let chain = tree.targets(at: location)
        let deltaX = dx * Self.pointsPerWheelNotch, deltaY = dy * Self.pointsPerWheelNotch
        for (index, node) in chain.enumerated() {
            guard let handler = node.handlers.scroll, handler.scrollBy(deltaX, deltaY) else { continue }
            let phaseHandler = chain[index...].compactMap(\.handlers.scrollPhase).first
            if scrollIdleAt == nil { phaseHandler?(.idle, .interacting) }
            scrollingPhaseHandler = phaseHandler
            scrollIdleAt = clock() + Self.scrollIdleInterval
            return
        }
    }

    private func endScroll() {
        scrollIdleAt = nil
        let handler = scrollingPhaseHandler
        scrollingPhaseHandler = nil
        handler?(.interacting, .idle)
    }
}
