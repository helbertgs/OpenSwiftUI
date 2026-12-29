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

/// Creates a preview of a OpenSwiftUI view.
///
/// Use this macro to display a OpenSwiftUI preview in the canvas.
/// You typically specify at least one preview macro for every ``View`` that your app defines to help you develop, test, and debug the view:
///
///     struct ContentView: View {
///         var body: some View {
///             // ...
///         }
///     }
///
///     #Preview {
///         ContentView()
///     }
///
/// If you include more than one preview in a source file, the canvas provides controls that enable you to select which to display when that source file is active.
/// The canvas labels the different previews with the line number where the preview appears in source.
/// To better identify the previews in the canvas, you can give them names.
/// For example if your ContentView takes a Boolean input, you can create named previews for each input state:
///
///     #Preview("Input true") {
///         ContentView(someInput: true)
///     }
///
///
///     #Preview("Input false") {
///         ContentView(someInput: false)
///     }
///
/// - Parameters:
///   - name: An optional display name for the preview. If you don’t specify a name, the canvas labels the preview using the line number where the preview appears in source.
///   - body: A ``ContentBuilder`` that produces a OpenSwiftUI view to preview. You typically specify one of your app’s custom views and optionally any inputs, model data, modifiers, and enclosing views that the custom view needs for normal operation.
///
/// Inside the preview, you can provide different inputs, model data, and other infrastructure that the view needs for normal operation.
/// For example, you can present a custom view as the sidebar inside a ``NavigationSplitView`` if that’s how your app uses the view.
///
/// Other preview macros provide different customization options.
/// For example, if you need to modify the appearance of a preview using one or more ``PreviewTrait``, instances, use the ``Preview(_:traits:_:body:)`` macro.
@freestanding(declaration)
public macro Preview(
    _ name: String? = nil,
    @ContentBuilder body: @escaping @MainActor () -> any View
) = #externalMacro(
    module: "OpenSwiftUIMacros",
    type: "PreviewMacro"
)

/// Creates a preview of a OpenSwiftUI view using the specified traits.
///
/// This macro behaves like ``Preview(_:body:)`` except that it also enables you to customize the appearance of the preview by adding one or more traits, which are instances of ``PreviewTrait``.
/// For example, you can display a preview at a fixed size using the ``fixedLayout(width:height:)`` trait:
///
///     #Preview(
///         "Content",
///         traits: .fixedLayout(width: 100, height: 100)
///     ) {
///         ContentView()
///
///     }
///
/// - Parameters:
///   - name: An optional display name for the preview. If you don’t specify a name, the canvas labels the preview using the line number where the preview appears in source.
///   - traits: A ``PreviewTrait`` instance that customizes the appearance of the preview.
///   - additionalTraits: Optional additional traits that further customize the preview.
///   - body: A ``ContentBuilder`` that produces a SwiftUI view to preview. You typically specify one of your app’s custom views and optionally any inputs, model data, modifiers, and enclosing views that the custom view needs for normal operation.
///
/// The macro ignores traits that don’t apply to the current context.
/// For example, the portrait trait has no impact on a Windows preview.
///
/// Other preview macros provide different customization options.
@freestanding(declaration)
macro Preview(
    _ name: String? = nil,
    traits: PreviewTrait<Preview.ViewTraits>,
    _ additionalTraits: PreviewTrait<Preview.ViewTraits>...,
    @ContentBuilder body: @escaping @MainActor () -> any View
) = #externalMacro(
    module: "OpenSwiftUIMacros",
    type: "PreviewMacro"
)
