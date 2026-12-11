//
// ViewChildren.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 09, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import OpenSpatial

// MARK: - The child-list mechanism (minimal `_makeViewList`)

//
// A container does not call `_makeView` on its content: the content (a `TupleView`, an `if`/`else`, an
// `AnyView`) may stand for several children, or for a different child tomorrow. The shape chosen for F9:
//
// * A view that expands into children adopts `_ViewChildrenProvider`. It appends its children, in order, to a
//   `ViewChildrenBuilder`, which calls `_makeView` on every leaf with the inputs the container prepared for that
//   slot (a position, a size and a proposal that read the container's placements).
// * `_childrenStructure(of:)` is a cheap fingerprint of the shape of the expansion: which branch is active,
//   which type an `AnyView` holds, how many children there are. The container keeps its built children while
//   the fingerprint is the same and rebuilds them (new attributes, old ones dropped) when it changes. That is
//   how a branch switch or an `AnyView` type change rebuilds the subtree, while a plain value change flows
//   through the child attributes without a rebuild.
// * Any other view is a leaf: one child, made by its own `_makeView`.
//
// The public `_makeViewList` (and `_ViewListInputs`/`_ViewListOutputs`) stay as they were; a full list
// pipeline belongs to the layout ADR.

/// A view that expands to children inside a container. The `Any` parameters hold a `_GraphValue<Self>` or a `Self`.
@MainActor
protocol _ViewChildrenProvider {
    /// The fingerprint of how `view` (a `Self`) expands.
    static func _childrenStructure(of view: Any) -> AnyHashable

    /// Appends the children of `view` (a `_GraphValue<Self>`) to `builder`, in order.
    static func _appendChildren(of view: Any, to builder: ViewChildrenBuilder)
}

/// Builds the children of a container: calls `_makeView` on each leaf with the inputs of its slot.
@MainActor
final class ViewChildrenBuilder {
    let graph: Graph

    private let makeInputs: (Int) -> _ViewInputs

    private(set) var outputs: [_ViewOutputs] = []

    init(graph: Graph, makeInputs: @escaping (Int) -> _ViewInputs) {
        self.graph = graph
        self.makeInputs = makeInputs
    }

    /// Adds `view`: its children if it expands, itself otherwise.
    func append<V: View>(_ view: _GraphValue<V>) {
        if let provider = V.self as? any _ViewChildrenProvider.Type {
            provider._appendChildren(of: view, to: self)
        } else {
            outputs.append(V._makeView(view: view, inputs: makeInputs(outputs.count)))
        }
    }

    /// Adds a child that is read from `read` each time the graph updates. `sample` fixes the child's type, and
    /// the last value read is kept if `read` yields nothing (the slot is going away).
    func appendChild<V: View>(sample: V, name: String, read: @escaping () -> V?) {
        let last = MutableBox(value: sample)
        let attribute = graph.rule(name: name) { () -> V in
            if let value = read() { last.value = value }
            return last.value
        }
        append(_GraphValue(attribute: attribute))
    }

    /// The fingerprint of `view`'s expansion: the provider's, or the view's type for a leaf.
    static func structure<V: View>(of view: V) -> AnyHashable {
        if let provider = V.self as? any _ViewChildrenProvider.Type {
            return provider._childrenStructure(of: view)
        }
        return AnyHashable(ObjectIdentifier(V.self))
    }
}

// MARK: - TupleView

extension TupleView: _ViewChildrenProvider {
    /// The elements of the tuple, as views. A value that is not a tuple is one element.
    private static func elements(of value: T) -> [any View] {
        let mirror = Mirror(reflecting: value)
        guard mirror.displayStyle == .tuple else { return (value as? any View).map { [$0] } ?? [] }
        return mirror.children.compactMap { $0.value as? any View }
    }

    static func _childrenStructure(of view: Any) -> AnyHashable {
        let tuple = view as! TupleView<T>
        return AnyHashable(elements(of: tuple.value).map { ViewChildrenBuilder.structure(of: $0) })
    }

    static func _appendChildren(of view: Any, to builder: ViewChildrenBuilder) {
        let value = view as! _GraphValue<TupleView<T>>
        for (index, element) in elements(of: value.wrappedValue.value).enumerated() {
            appendElement(element, at: index, of: value, to: builder)
        }
    }

    private static func appendElement<V: View>(
        _ sample: V, at index: Int, of value: _GraphValue<TupleView<T>>, to builder: ViewChildrenBuilder,
    ) {
        builder.appendChild(sample: sample, name: "\(V.self)[\(index)]") {
            let all = elements(of: value.wrappedValue.value)
            return index < all.count ? all[index] as? V : nil
        }
    }
}

// MARK: - _ConditionalContent

extension _ConditionalContent: _ViewChildrenProvider where TrueContent: View, FalseContent: View {
    @MainActor
    static func _childrenStructure(of view: Any) -> AnyHashable {
        let content = view as! _ConditionalContent<TrueContent, FalseContent>
        switch content.storage {
        case let .trueContent(value):
            return AnyHashable(["true", ViewChildrenBuilder.structure(of: value)] as [AnyHashable])
        case let .falseContent(value):
            return AnyHashable(["false", ViewChildrenBuilder.structure(of: value)] as [AnyHashable])
        }
    }

    @MainActor
    static func _appendChildren(of view: Any, to builder: ViewChildrenBuilder) {
        let value = view as! _GraphValue<_ConditionalContent<TrueContent, FalseContent>>
        switch value.wrappedValue.storage {
        case let .trueContent(sample):
            builder.appendChild(sample: sample, name: "\(TrueContent.self)") {
                if case let .trueContent(current) = value.wrappedValue.storage { current } else { nil }
            }
        case let .falseContent(sample):
            builder.appendChild(sample: sample, name: "\(FalseContent.self)") {
                if case let .falseContent(current) = value.wrappedValue.storage { current } else { nil }
            }
        }
    }
}

// MARK: - AnyView

extension AnyView: _ViewChildrenProvider {
    static func _childrenStructure(of view: Any) -> AnyHashable {
        let anyView = view as! AnyView
        guard let wrapped = anyView.storage.wrappedView else { return AnyHashable("empty") }
        return AnyHashable(["any", ViewChildrenBuilder.structure(of: wrapped)] as [AnyHashable])
    }

    static func _appendChildren(of view: Any, to builder: ViewChildrenBuilder) {
        let value = view as! _GraphValue<AnyView>
        guard let wrapped = value.wrappedValue.storage.wrappedView else { return }
        appendWrapped(wrapped, of: value, to: builder)
    }

    private static func appendWrapped<V: View>(
        _ sample: V, of value: _GraphValue<AnyView>, to builder: ViewChildrenBuilder,
    ) {
        builder.appendChild(sample: sample, name: "AnyView<\(V.self)>") {
            value.wrappedValue.storage.wrappedView as? V
        }
    }
}
