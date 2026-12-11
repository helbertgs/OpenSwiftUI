//
// TimeZoneKey.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on May 25, 2022.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import Swift

struct TimeZoneKey: EnvironmentKey {
  public static var defaultValue: TimeZone {
    .current
  }
}

extension EnvironmentValues {
  /// The current time zone that views should use when handling dates.
  public var timeZone: TimeZone {
    get { self[TimeZoneKey.self] }
    set { self[TimeZoneKey.self] = newValue }
  }
}
