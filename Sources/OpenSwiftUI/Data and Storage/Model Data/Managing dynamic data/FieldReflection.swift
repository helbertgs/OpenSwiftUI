//
// FieldReflection.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 11, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Synchronization

// The three runtime entry points `_forEachField` is built on. They are exported by the Swift runtime
// but are not public API, so ``FieldReflection/fallbackFields(of:)`` exists as a safety net (ADR 0002, D-32, R-34).

private struct RuntimeFieldMetadata {
    var name: UnsafePointer<CChar>?
    var freeFunc: (@convention(c) (UnsafePointer<CChar>?) -> Void)?
    var isStrong: Bool
    var isVar: Bool
}

@_silgen_name("swift_reflectionMirror_recursiveCount")
private func runtimeFieldCount(_ type: Any.Type) -> Int

@_silgen_name("swift_reflectionMirror_recursiveChildMetadata")
private func runtimeFieldMetadata(
    _ type: Any.Type, index: Int, fieldMetadata: UnsafeMutablePointer<RuntimeFieldMetadata>,
) -> Any.Type

@_silgen_name("swift_reflectionMirror_recursiveChildOffset")
private func runtimeFieldOffset(_ type: Any.Type, index: Int) -> Int

/// Discovers the stored fields of a type: name, byte offset and type.
///
/// Used to find the `DynamicProperty` fields of a view (`@State`, `@Environment`, …) when its node is built.
enum FieldReflection {
    /// A stored field of a struct.
    struct Field: @unchecked Sendable {
        /// The declared name, for example `_count` for `@State var count`.
        let name: String
        /// The byte offset of the field inside the struct.
        let offset: Int
        /// The field's type.
        let type: Any.Type
    }

    private static let cache = Mutex<[ObjectIdentifier: [Field]]>([:])

    /// The stored fields of `type`, in declaration order. Cached per type.
    static func fields(of type: Any.Type) -> [Field] {
        let key = ObjectIdentifier(type)
        if let cached = cache.withLock({ $0[key] }) { return cached }
        let fields = runtimeFields(of: type)
        cache.withLock { $0[key] = fields }
        return fields
    }

    /// Reads the fields through the Swift runtime, without needing an instance.
    static func runtimeFields(of type: Any.Type) -> [Field] {
        let count = runtimeFieldCount(type)
        guard count > 0 else { return [] }
        return (0 ..< count).map { index in
            var metadata = RuntimeFieldMetadata(name: nil, freeFunc: nil, isStrong: false, isVar: false)
            let fieldType = runtimeFieldMetadata(type, index: index, fieldMetadata: &metadata)
            defer { metadata.freeFunc?(metadata.name) }
            let name = metadata.name.map { String(cString: $0) } ?? ""
            return Field(name: name, offset: runtimeFieldOffset(type, index: index), type: fieldType)
        }
    }

    /// The fallback: reads the fields of `value` with `Mirror` and computes the offsets from
    /// `MemoryLayout` (declaration order plus alignment).
    ///
    /// Needs an instance, and reports the dynamic type of each field (an `any P` field reports its payload type).
    static func fallbackFields(of value: Any) -> [Field] {
        var offset = 0
        return Mirror(reflecting: value).children.map { child in
            let type = Swift.type(of: child.value)
            let (size, alignment) = layout(of: type)
            offset = (offset + alignment - 1) / alignment * alignment
            defer { offset += size }
            return Field(name: child.label ?? "", offset: offset, type: type)
        }
    }

    private static func layout(of type: Any.Type) -> (size: Int, alignment: Int) {
        func open<T>(_: T.Type) -> (Int, Int) { (MemoryLayout<T>.size, MemoryLayout<T>.alignment) }
        return open(type)
    }
}
