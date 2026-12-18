import Foundation

/// Declares a preview that can be discovered by the OpenSwiftUI preview runtime.
///
///     #Preview("Home") {
///         ContentView()
///     }
///
/// - Parameters:
///   - name: Optional display name.
///   - id: Optional stable identifier.
///   - content: A closure that creates the preview view.
///
/// The declaration records the preview in the binary that contains it, so the
/// preview runtime can list it without running any view code.
@freestanding(declaration)
public macro Preview<Content: View>(
    _ name: String? = nil,
    id: String? = nil,
    @ViewBuilder content: () -> Content
) = #externalMacro(
    module: "OpenSwiftUIMacros",
    type: "PreviewMacro"
)
