# Troubleshooting

Find the cause of a crash or of something that does not happen.

## Overview

Most problems come from a modifier applied in the wrong place. <doc:CoreConcepts> shows the order that
works.

### The app stops when a view reads navigationAction

The view is not inside an ``NKNavigationStack`` or the detail column of an ``NKNavigationSplitView``.
A sidebar is outside of the stack; send a scene action from it, as in <doc:SplitViews>.

### The app stops when a view is resolved

Either nothing was registered around the view that reads `viewResolver`, or the type being resolved
was never registered. With a sheet, popover or cover, the `viewResolver(for:_:)` calls have to be
applied after the presentation modifier.

### Pushing does nothing or shows an error screen

The type of the item has no ``SwiftUICore/View/nkNavigationDestination(for:destination:)`` inside the
stack. The type has to match exactly: an enum that wraps a registered model is another type, and needs
its own destination or a <doc:DestinationTransformers>.

### An action is not received

Check these in order:

- ``SwiftUICore/View/sceneActionEnabled()`` is applied around both the sender and the handler.
- It is applied only once. A second call further down starts another scene.
- The handler is on screen, or covered, when the action is sent. There is no replay for handlers that
  appear later.
- The type that is sent is the type that is handled. `sceneAction(AppAction.logout)` does not reach a
  handler of `SessionAction`.

### The saved stack is nil

``NavigationAction/codable`` is `nil` when any item in the stack is not `Codable`. See
<doc:SavingAndRestoring>.

### The console says a resolver is already registered

Two registrations for the same type were found. The outer one is used.

### The view model is created again

``ObjectConnection`` creates a new one when the input is not equal to the previous one. Check that the
input does not carry a value that differs on every evaluation, such as a new `UUID`, date or
``Closure``.
