
import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

public struct PreviewMacro: DeclarationMacro {

    public static func expansion(
        of node: some FreestandingMacroExpansionSyntax,
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {

        let arguments = node.arguments

        guard let closure = node.trailingClosure ?? arguments
            .compactMap({ $0.expression.as(ClosureExprSyntax.self) })
            .first
        else {
            throw MacroExpansionErrorMessage("Preview requires a content closure.")
        }

        guard let location = context.location(
            of: node,
            at: .afterLeadingTrivia,
            filePathMode: .fileID
        ) else {
            throw MacroExpansionErrorMessage("Preview source location is unavailable.")
        }

        guard let filePath = context.location(
            of: node,
            at: .afterLeadingTrivia,
            filePathMode: .filePath
        )?.file.trimmedDescription else {
            throw MacroExpansionErrorMessage("Preview source path is unavailable.")
        }

        let fileExpression = location.file.trimmedDescription
        let line = location.line.trimmedDescription
        let column = location.column.trimmedDescription

        let nameExpression = arguments
            .first(where: { $0.label == nil && !$0.expression.is(ClosureExprSyntax.self) })?
            .expression.trimmedDescription
            ?? "nil"

        let idExpression = arguments
            .first(where: { $0.label?.text == "id" })?
            .expression.trimmedDescription
            ?? "nil"

        let defaultName = String(reflecting: "Preview \(line)")
        let defaultID = String(reflecting: stableIdentifier(file: fileExpression, line: line, column: column))
        let entry = context.makeUniqueName("preview")
        let slot = context.makeUniqueName("previewSlot")

        let closureSource = closure.trimmedDescription

        // The entry function builds the registration; the section variable lets the runtime find it
        // without a catalog. Only Mach-O sections are supported at the moment.
        let declaration: DeclSyntax = """
        #if canImport(Darwin)
        /// Writes the registration of this preview to `out` without invoking its view builder.
        private func \(entry)(_ out: UnsafeMutableRawPointer) {
            // The pointer is used only inside this synchronous call.
            nonisolated(unsafe) let destination = out
            MainActor.assumeIsolated {
                /// Builds the preview content using the view builder.
                func __openswiftui_buildContent<Content: View>(
                    @ViewBuilder _ content: () -> Content
                ) -> Content {
                    content()
                }

                let __openswiftui_id: String? = \(raw: idExpression)
                let __openswiftui_name: String? = \(raw: nameExpression)
                let __openswiftui_descriptor = PreviewDescriptor(
                    id: __openswiftui_id ?? \(raw: defaultID),
                    name: __openswiftui_name ?? \(raw: defaultName),
                    sourceLocation: SourceLocation(
                        file: \(raw: fileExpression),
                        line: \(raw: line),
                        column: \(raw: column)
                    ),
                    factory: {
                        AnyView(__openswiftui_buildContent(\(raw: closureSource)))
                    }
                )
                destination.initializeMemory(
                    as: _PreviewRegistration.self,
                    to: _PreviewRegistration(
                        descriptor: __openswiftui_descriptor,
                        explicitID: __openswiftui_id,
                        sourcePath: \(raw: filePath)
                    )
                )
            }
        }

        /// Records the entry function in the section the preview runtime reads.
        @section("__DATA,__ospreviews") @used
        private let \(slot): @convention(c) (UnsafeMutableRawPointer) -> Void = \(entry)
        #endif
        """

        return [declaration]
    }

    private static func stableIdentifier(
        file: String,
        line: String,
        column: String
    ) -> String {
        let input = "\(file):\(line):\(column)"

        var hash: UInt64 = 14_695_981_039_346_656_037

        for byte in input.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 1_099_511_628_211
        }

        return String(hash, radix: 16)
    }
}
