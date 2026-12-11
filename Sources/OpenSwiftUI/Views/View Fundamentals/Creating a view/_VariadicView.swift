public enum _VariadicView {
    public typealias Root = _VariadicView_Root
    public typealias ViewRoot = _VariadicView_ViewRoot
    public typealias Children = _VariadicView_Children
    public typealias UnaryViewRoot = _VariadicView_UnaryViewRoot
    public typealias MultiViewRoot = _VariadicView_MultiViewRoot

    public struct Tree<Root: _VariadicView_Root, Content> {
        public var root: Root
        public var content: Content

        init(root: Root, content: Content) {
            self.root = root
            self.content = content
        }

        public init(_ root: Root, @ViewBuilder content: () -> Content) {
            self.root = root
            self.content = content()
        }
    }
}

public protocol _VariadicView_Root {
    static var _viewListOptions: Int { get }
}

public extension _VariadicView_Root {
    static var _viewListOptions: Int {
        1
    }

    static func _viewListCount(
        inputs _: _ViewListCountInputs, body _: (_ViewListCountInputs) -> Int?,
    ) -> Int? {
        nil
    }
}

public protocol _VariadicView_ViewRoot: _VariadicView_Root {
    static func _makeView(
        root: _GraphValue<Self>, inputs: _ViewInputs, body: (_Graph, _ViewInputs) -> _ViewListOutputs,
    ) -> _ViewOutputs
    static func _makeViewList(
        root: _GraphValue<Self>, inputs: _ViewListInputs,
        body: @escaping (_Graph, _ViewListInputs) -> _ViewListOutputs,
    ) -> _ViewListOutputs
    static func _viewListCount(inputs: _ViewListCountInputs, body: (_ViewListCountInputs) -> Int?)
        -> Int?
    associatedtype Body: View
    @ViewBuilder func body(children: _VariadicView.Children) -> Self.Body
}

public extension _VariadicView_ViewRoot where Self.Body == Never {
    func body(children _: _VariadicView.Children) -> Never {
        fatalError()
    }
}

public protocol _VariadicView_UnaryViewRoot: _VariadicView_ViewRoot {}

public extension _VariadicView_UnaryViewRoot {
    static func _makeViewList(
        root _: _GraphValue<Self>, inputs _: _ViewListInputs,
        body _: @escaping (_Graph, _ViewListInputs) -> _ViewListOutputs,
    ) -> _ViewListOutputs {
        fatalError("not implemented yet")
    }

    static func _viewListCount(
        inputs _: _ViewListCountInputs, body _: (_ViewListCountInputs) -> Int?,
    ) -> Int? {
        fatalError("not implemented yet")
    }
}

public protocol _VariadicView_MultiViewRoot: _VariadicView_ViewRoot {}

public extension _VariadicView_MultiViewRoot {
    static func _makeView(
        root _: _GraphValue<Self>, inputs _: _ViewInputs, body _: (_Graph, _ViewInputs) -> _ViewListOutputs,
    ) -> _ViewOutputs {
        fatalError("not implemented yet")
    }

    static func _viewListCount(
        inputs _: _ViewListCountInputs, body _: (_ViewListCountInputs) -> Int?,
    ) -> Int? {
        fatalError("not implemented yet")
    }
}

public struct _VariadicView_Children {}

public extension _VariadicView_ViewRoot {
    static func _makeView(
        root _: _GraphValue<Self>, inputs _: _ViewInputs, body _: (_Graph, _ViewInputs) -> _ViewListOutputs,
    ) -> _ViewOutputs {
        fatalError("not implemented yet")
    }

    static func _makeViewList(
        root _: _GraphValue<Self>, inputs _: _ViewListInputs,
        body _: @escaping (_Graph, _ViewListInputs) -> _ViewListOutputs,
    ) -> _ViewListOutputs {
        fatalError("not implemented yet")
    }

    static func _viewListCount(inputs _: _ViewListCountInputs) -> Int? {
        fatalError("not implemented yet")
    }
}

extension _VariadicView.Tree: View where Root: _VariadicView_ViewRoot, Content: View {
    public typealias Body = Never

    public static func _makeView(
        view _: _GraphValue<_VariadicView.Tree<Root, Content>>, inputs _: _ViewInputs,
    ) -> _ViewOutputs {
        fatalError("not implemented yet")
    }

    public static func _makeViewList(
        view _: _GraphValue<_VariadicView.Tree<Root, Content>>, inputs _: _ViewListInputs,
    ) -> _ViewListOutputs {
        fatalError("not implemented yet")
    }

    public static func _viewListCount(inputs _: _ViewListCountInputs) -> Int? {
        fatalError("not implemented yet")
    }
}
