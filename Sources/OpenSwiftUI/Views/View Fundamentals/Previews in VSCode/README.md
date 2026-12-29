# Previews in Xcode
Generate dynamic, interactive previews of your custom views.
# Overview
When you create a custom View with OpenSwiftUI, VS Code can display a preview of the view’s content that stays up-to-date as you make changes to the view’s code. You use one of the preview macros — like ``Preview(_:body:)`` — to tell VS Code what to display. VS Code shows the preview in a canvas beside your code.

Different preview macros enable different kinds of configuration. For example, you can add traits that affect the preview’s appearance using the ``Preview(_:traits:_:body:)`` macro or add custom viewpoints for the preview using the ``Preview(_:traits:body:cameras:)`` macro. 
You can also check how your view behaves inside a specific scene type.