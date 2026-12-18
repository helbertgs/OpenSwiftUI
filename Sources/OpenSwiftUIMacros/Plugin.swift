
import SwiftCompilerPlugin
import SwiftSyntaxMacros

@main
struct OpenSwiftUIMacroPlugin: CompilerPlugin {
    let providingMacros: [Macro.Type] = [
        PreviewMacro.self
    ]
}
