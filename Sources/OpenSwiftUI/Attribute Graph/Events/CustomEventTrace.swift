//
// CustomEventTrace.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Oct 29, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import Synchronization

enum CustomEventTrace {
    static var isEnabled: Bool {
        fatalError("not implemented yet")
    }

    static func getNextTraceID(id _: consuming Atomic<Int>) -> Int {
        fatalError("not implemented yet")
    }

    static func instantiate<A>(root _: Subgraph, closure _: () -> A) -> A {
        fatalError("not implemented yet")
    }

    static func startAction(_: Int, _: CustomEventTrace.ActionEventType.Reason?) {
        fatalError("not implemented yet")
    }

    static func animationEnd(_: AnyAttribute?) {
        fatalError("not implemented yet")
    }

    static func finishAction(_: Int, _: CustomEventTrace.ActionEventType.Reason?) {
        fatalError("not implemented yet")
    }

    static func animationTick(onMain _: Bool, time _: Double) {
        fatalError("not implemented yet")
    }

    static func enqueueAction(_: Int, _: CustomEventTrace.ActionEventType.Reason?) {
        fatalError("not implemented yet")
    }

    static func uninstantiate<A>(root _: Subgraph, closure _: () -> A) -> A {
        fatalError("not implemented yet")
    }

    static func additionalInfo(_: Int, info _: AnyAttribute?) {
        fatalError("not implemented yet")
    }

    static func animationBegin(
        attribute _: AnyAttribute?, propertyType _: Any.Type, function _: Animation.Function,
    ) {
        fatalError("not implemented yet")
    }

    static func instantiateEnd(_: Subgraph) {
        fatalError("not implemented yet")
    }

    static func setNeedsUpdate(values _: ViewGraphRootValues, graph _: Graph) {
        fatalError("not implemented yet")
    }

    static func transactionEnd(_: Int) {
        fatalError("not implemented yet")
    }

    static func instantiateBegin(_: Subgraph) {
        fatalError("not implemented yet")
    }

    static func transactionBegin(_: Int) {
        fatalError("not implemented yet")
    }

    static func animationRetarget(
        attribute _: AnyAttribute?, propertyType _: Any.Type, function _: Animation.Function,
    ) {
        fatalError("not implemented yet")
    }

    static func dynamicBodyUpdate(buffer _: _DynamicPropertyBuffer, hasValue _: Bool, bodyChanged _: Bool) {
        fatalError("not implemented yet")
    }

    static func isCategoryEnabled(_: CustomEventCategory) -> Bool {
        fatalError("not implemented yet")
    }

    static func transactionAppend(to _: Int) {
        fatalError("not implemented yet")
    }

    static func setEnabledCategory(_: CustomEventCategory, enabled _: Bool) {
        fatalError("not implemented yet")
    }

    static func transactionEnqueue(_: Int) {
        fatalError("not implemented yet")
    }

    static func animationAttrUpdate(_: AnyAttribute?) {
        fatalError("not implemented yet")
    }

    static func recordGraphHostRoot(
        _: Graph?, _: Subgraph, newRoot _: Subgraph, _: GraphHost,
    ) {
        fatalError("not implemented yet")
    }

    static func recordNamedProperty<A>(_: ViewGraphRootValues, _: Attribute<A>)
        -> Attribute<A>
    {
        fatalError("not implemented yet")
    }

    static func animationScheduleTick(attribute _: AnyAttribute?, time _: Double) {
        fatalError("not implemented yet")
    }

    static func observableFireWithTransaction(
        transaction _: Int, key _: AnyKeyPath?, attribute _: AnyAttribute,
    ) {
        fatalError("not implemented yet")
    }

    static func transactionContinueAsContinuation(_: GraphHost) {
        fatalError("not implemented yet")
    }

    static func transactionContinueAsNewTransaction(_: Int) {
        fatalError("not implemented yet")
    }

    static func trace(_: CustomEventCategory, _: Int, value _: some Any) {
        fatalError("not implemented yet")
    }

    static func register(graph _: Graph) {
        fatalError("not implemented yet")
    }
}
