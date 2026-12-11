import Foundation

public struct _SizeFittingRoot: _VariadicView.UnaryViewRoot {
    var axes: Axis.Set

    public static func _makeView(
        root _: _GraphValue<_SizeFittingRoot>, inputs _: _ViewInputs,
        body _: (_Graph, _ViewInputs) -> _ViewListOutputs,
    ) -> _ViewOutputs {
        fatalError("not implemented yet")
    }
}
