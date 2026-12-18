import SwiftParser
import SwiftSyntax
import SwiftSyntaxMacroExpansion
import SwiftSyntaxMacros
import Testing
@testable import OpenSwiftUIMacros

struct PreviewMacroTests {
    /// Verifies expansion failures produce diagnostics at the macro invocation.
    @Test(arguments: [
        ("#Preview()", "Preview requires a content closure."),
        ("#Preview { EmptyView() }", "Preview source location is unavailable."),
    ])
    func reportsExpansionError(source: String, message: String) throws {
        let file = Parser.parse(source: "\n" + source)
        let node = try #require(file.statements.first?.item.as(MacroExpansionExprSyntax.self))
        let context = BasicMacroExpansionContext()

        do {
            _ = try PreviewMacro.expansion(of: node, in: context)
            Issue.record("Expected macro expansion to fail")
        } catch {
            context.addDiagnostics(from: error, node: node)
        }

        let diagnostic = try #require(context.diagnostics.first)
        #expect(context.diagnostics.count == 1)
        #expect(diagnostic.message == message)
        #expect(diagnostic.position.utf8Offset == 1)
    }
}
