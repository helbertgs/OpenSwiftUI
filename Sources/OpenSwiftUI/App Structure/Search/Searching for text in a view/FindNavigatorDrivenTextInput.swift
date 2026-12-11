//
//  FindNavigatorDrivenTextInput.swift
//  OpenSwiftUI
//
//  Created by Helbert Gomes on 2026-12-10.
//


/// The status of the find navigator for views which support text editing.
///
/// Views which support text editing can use this information to implement a
/// a find navigator that is controlled using the modifiers used for
/// controlling the find navigator throughout the rest of SwiftUI.
///
/// For example, the following shows a minimal find navigator implementation
/// driven by the find context which falls back to local state if no
/// `isPresented` binding is provided:
///
///     struct FindNavigatorDrivenTextInput: View {
///         @State private var text: String = ""
///         @State private var showFindNavigator = false
///         @Environment(\.findContext) var findContext
///         var body: some View {
///             MyTextInputView(text: $text)
///                 .overlay(alignment: .topTrailing) {
///                     if let context = findContext &&
///                         context.isPresented?.wrappedValue ?? showFindNavigator
///                     {
///                         HStack {
///                             FindInputView(text: text)
///                             if context.allowedOperations == .findAndReplace {
///                                 ReplaceInputView(text: $text)
///                             }
///                             Button("Close") {
///                                 context.isPresented?.wrappedValue = false
///                                 showFindNavigator = false
///                             }
///                         }
///                     } else {
///                         Button("Show Find Navigator") {
///                             context.isPresented?.wrappedValue = true
///                             showFindNavigator = true
///                         }
///                     }
///                 }
///         }
///     }
public struct FindContext : /*Equatable, Hashable, */ Sendable {

    /// A binding controlling if the find navigator is presented, or nil if no
    /// binding has been provided via the ``View/findNavigator(isPresented:)``
    /// modifier.
    public var isPresented: Binding<Bool>?

    /// If the find navigators in this context should support replacing.
    public var supportsReplace: Bool

    init(isPresented: Binding<Bool>? = nil, supportsReplace: Bool) {
        self.isPresented = isPresented
        self.supportsReplace = supportsReplace
    }
}
