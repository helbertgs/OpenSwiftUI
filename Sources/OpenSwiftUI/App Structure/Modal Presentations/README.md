# Modal presentations
Present content in a separate view that offers focused interaction.
# Overview
To draw attention to an important, narrowly scoped task, you display a modal presentation, like an alert, popover, sheet, or confirmation dialog.

In OpenSwiftUI, you create a modal presentation using a view modifier that defines how the presentation looks and the condition under which OpenSwiftUI presents it. 
OpenSwiftUI detects when the condition changes and makes the presentation for you. 
Because you provide a [Binding]() to the condition that initiates the presentation, OpenSwiftUI can reset the underlying value when the user dismisses the presentation.
