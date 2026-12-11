//
// _TraitWritingModifier.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Jul 27, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import Foundation

@frozen
public struct _TraitWritingModifier<Trait: _ViewTraitKey> {
    public let value: Trait.Value

    @inlinable public init(value: Trait.Value) {
        self.value = value
    }

    public static func _makeView(
        modifier _: _GraphValue<_TraitWritingModifier<Trait>>,
        inputs _: _ViewInputs,
        body _: @escaping (_Graph, _ViewInputs) -> _ViewOutputs,
    ) -> _ViewOutputs {
        fatalError("not implemented yet")
    }

    public static func _makeViewList(
        modifier _: _GraphValue<_TraitWritingModifier<Trait>>,
        inputs _: _ViewListInputs,
        body _: @escaping (_Graph, _ViewListInputs) -> _ViewListOutputs,
    ) -> _ViewListOutputs {
        fatalError("not implemented yet")
    }

    public static func _viewListCount(
        inputs _: _ViewListCountInputs,
        body _: (_ViewListCountInputs) -> Int?,
    ) -> Int? {
        fatalError("not implemented yet")
    }
}

extension _TraitWritingModifier: ViewModifier {
    public typealias Body = Never
}
