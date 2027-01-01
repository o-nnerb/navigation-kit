# Scene Actions

Let a view ask for something without knowing which view does it.

## Overview

A login screen has to tell the app that the user signed in. A list has to report an error that some
alert, far up in the hierarchy, will show. Neither should hold a reference to the view that reacts.

A scene action is a `Hashable` value sent through the environment. Whoever sends it does not know who
handles it; whoever handles it does not know who sent it. Actions are matched by their type.

### Enable the scene

Actions travel inside a scene, created by ``SwiftUICore/View/sceneActionEnabled()``. Call it once, above
every view that sends or handles actions. The `App` is the natural place:

```swift
WindowGroup {
    RootView()
        .sceneActionEnabled()
}
```

Without it the views do not share a scene and nothing is delivered. Calling it a second time further
down starts another scene, and what is sent below it does not reach the handlers above.

### Send an action

Define the action as a type, usually an enum, and call ``SceneAction`` from the environment:

```swift
enum SessionAction: Hashable {
    case authenticated
    case logout
}

struct LoginCoordinator: View {
    @Environment(\.sceneAction) private var sceneAction

    var body: some View {
        LoginView(onSuccess: {
            sceneAction(SessionAction.authenticated)
        })
    }
}
```

If no view handles the type, nothing happens.

### Handle an action

``SwiftUICore/View/sceneAction(for:perform:)`` runs a closure for each action of a type:

```swift
struct RootView: View {
    @State private var session = Session()

    var body: some View {
        content
            .sceneAction(for: SessionAction.self) { action in
                switch action {
                case .authenticated:
                    session.refresh()
                case .logout:
                    session.signOut()
                }
            }
    }
}
```

The handler keeps listening while another screen covers the view, so the root of a stack still
receives the actions sent from the screens pushed on top of it. It stops when the view leaves the
hierarchy. An action sent while no handler exists is dropped; a handler that appears afterwards does
not receive it.

Several views can handle the same type, and each one receives every action.

### Present something for an action

Alerts, confirmation dialogs, sheets, popovers and full-screen covers can be driven by an action, with
the modifier owning the presentation state. See <doc:PresentingFromActions>.

### Translate an action

A module should handle its own actions, not the ones of the whole app.
``SwiftUICore/View/sceneActionTransformer(for:_:)`` receives an action of one type and sends another:

```swift
content
    .sceneActionTransformer(for: AppAction.self) { transformer, action in
        switch action {
        case .error(let failure):
            transformer(failure)
        default:
            break
        }
    }
```

Here an `AppAction.error` also reaches the handlers of `Failure`, such as the alert above. The original
action is not consumed, so its own handlers still receive it. Not calling the transformer sends
nothing. <doc:ModularApps> uses this to connect modules.
