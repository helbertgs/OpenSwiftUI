//
// _GestureOutputs.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

/// The result of ``Gesture/_makeGesture(gesture:inputs:)``: the state machine of the gesture.
@MainActor
public struct _GestureOutputs<Value> {
    let node: GestureNode<Value>

    init(_ node: GestureNode<Value>) {
        self.node = node
    }
}