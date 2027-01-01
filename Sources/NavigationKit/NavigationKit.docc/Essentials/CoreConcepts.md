# Core Concepts

What travels through the environment, which piece to use for each job and where each modifier goes.

## Overview

NavigationKit has no router object to create or pass around. Each feature is a value that a view reads
from the environment and a modifier, higher in the hierarchy, that says what the value does. A view
names what it wants with a `Hashable` model or action, and never names another view.

### Pick the piece for the job

| To do this | Send or read | Set up with |
| --- | --- | --- |
| Push or pop a screen | ``NavigationAction`` | ``NKNavigationStack`` and ``SwiftUICore/View/nkNavigationDestination(for:destination:)`` |
| Put a screen in place, such as a root or a tab | ``ViewResolver`` | ``SwiftUICore/View/viewResolver(for:_:)`` |
| Tell someone else that something happened | ``SceneAction`` | ``SwiftUICore/View/sceneActionEnabled()`` and ``SwiftUICore/View/sceneAction(for:perform:)`` |
| Present an alert, dialog, sheet or cover | ``SceneAction`` | <doc:PresentingFromActions> |
| Keep the view model of a screen | ``ObjectConnection`` | nothing |

All of them find things by type. Two destinations, resolvers or handlers are told apart by the Swift
type of the model or action, so give each meaning its own type instead of passing around `String` or
`Int`.

### Where each modifier goes

The environment flows from the outside in: a view sees what was applied around it. A modifier written
later in a chain is further out. This is the order that works for an app:

```swift
@main
struct MyApp: App {
    var body: some Scene {
        WindowGroup {
            NKNavigationStack {
                HomeView()
                    // Inside the stack: the destinations.
                    .nkNavigationDestination(for: ProfileScene.self) { ProfileView(scene: $0) }
            }
            // Around what presents and handles.
            .sceneActionSheet(for: HelpScene.self)
            // Around everything that resolves a view, including the presentation above.
            .viewResolver(for: HelpScene.self) { HelpView(scene: $0) }
            // Outermost: every view above shares this scene.
            .sceneActionEnabled()
        }
    }
}
```

Destinations are applied inside the stack, as with SwiftUI's `navigationDestination`. The screens they
build receive the navigation action, the scene and the view resolver of the view that registered them.

### Models are values

A destination, a resolver input and a scene action are plain `Hashable` values, so they can live in a
module with no views. That is what lets one feature open another without importing it, as in
<doc:ModularApps>.

Destinations and resolver inputs also have to be `Sendable`. Swift infers it for most structs and enums
inside a module; a `public` type has to declare it.

Equality matters. The stack finds an item by its type and `==`, so two equal items of the same type
are one item for ``NavigationAction/contains(_:)`` and the removal operations, and items of different
types never match. ``ObjectConnection`` keeps the view model while the input is equal. Put in the model what identifies the screen, not data that changes
while it is shown.
