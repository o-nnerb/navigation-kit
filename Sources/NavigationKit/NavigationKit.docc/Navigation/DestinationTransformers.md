# Destination Transformers

Navigate with one type while the destinations are registered for another.

## Overview

Sometimes the code that navigates knows a wider type than the one a destination was registered for.
A module may expose a single enum with its screens, while the destinations are registered for the
model of each one. ``SwiftUICore/View/navigationDestinationTransformer(for:closure:)`` bridges them.

### Map an enum to its models

```swift
enum UsersFeatureScene: Hashable {
    case users(UsersScene)
    case user(UserScene)
}

content
    .nkNavigationDestination(for: UsersScene.self) { UsersCoordinator($0) }
    .nkNavigationDestination(for: UserScene.self) { UserCoordinator($0) }
    .navigationDestinationTransformer(for: UsersFeatureScene.self) { transformer, scene in
        switch scene {
        case .users(let scene):
            transformer(scene)
        case .user(let scene):
            transformer(scene)
        }
    }
```

A call such as `navigationAction.append(UsersFeatureScene.user(scene))` pushes `UserScene`. The
transformer also applies to `remove(_:)`, `removeUntil(_:)`, `removeIncluding(_:)` and `contains(_:)`,
so the same value that pushed a screen finds it again.

Apply the transformer after the destinations, as above, so the screens they build use it too.

### Items that are not transformed

If the closure does not call the transformer for an item passed to `append(_:)` or `setItems(_:)`,
the item is used as it came, so it needs a destination of its own.

### Replacing the stack

`setItems(_:)` runs the closure for each item and replaces the stack with the results, in order. They
can turn into different types, so one call can set a stack of different screens:

```swift
navigationAction.setItems([
    UsersFeatureScene.users(users),
    UsersFeatureScene.user(user)
])
```

An item for which the transformer is not called keeps its place in the stack.

### Keep the stack Codable

The closure calls the overload of ``NavigationDestinationTransformer`` that matches the model. A
`Codable` model stays `Codable` after the transformation, which is what
<doc:SavingAndRestoring> needs.

Register one transformer per type. When there are two for the same type, the outer one is used and the
inner one is ignored, with a message in the console.
