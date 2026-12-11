//
// ShaderStage.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

@preconcurrency import OpenGLAD

/// One programmable stage of a program.
enum ShaderStage: Sendable {
  case vertex
  case fragment
  case geometry
}

