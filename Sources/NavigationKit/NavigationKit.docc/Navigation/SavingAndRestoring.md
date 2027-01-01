# Saving and Restoring the Stack

Open a deep link, start a stack with screens already in it and bring it back after a relaunch.

## Overview

There are two ways to start from something other than the root. A list of items of one type describes
a deep link. The ``NavigationAction/CodableRepresentation`` of a stack brings back exactly what was
saved, with screens of any type.

### Start with screens already stacked

Pass the items to the initializer of ``NKNavigationStack``, the last one being on top:

```swift
NKNavigationStack([OrdersRoute.list, .detail(7)]) {
    HomeView()
        .nkNavigationDestination(for: OrdersRoute.self) { OrdersDestination(route: $0) }
}
```

When the stack is already on screen, for example when a URL is opened, call `setItems(_:)` from a view
inside it:

```swift
content.onOpenURL { url in
    guard let id = Int(url.lastPathComponent) else {
        return
    }

    navigationAction.setItems([OrdersRoute.list, .detail(id)])
}
```

### Encode the stack

``NavigationAction/codable`` describes the stack in a form that can be encoded. It is `nil` when an
item in the stack is not `Codable`. Make the model `Codable` and it is pushed with the `Codable`
overloads of `append(_:)` and `setItems(_:)`, which are chosen by the compiler when the type of the
item is known where the call is made.

A model that holds a ``Closure`` cannot be `Codable`, so a stack that contains one has no
representation. See <doc:ReturningResults>.

### Save and restore

Pass the decoded value to the initializer of ``NKNavigationStack``. A `nil` representation starts the
stack empty.

```swift
enum StackStore {
    private static let key = "navigation.stack"

    static func save(_ representation: NavigationAction.CodableRepresentation?) {
        let data = representation.flatMap { try? JSONEncoder().encode($0) }
        UserDefaults.standard.set(data, forKey: key)
    }

    static func load() -> NavigationAction.CodableRepresentation? {
        UserDefaults.standard.data(forKey: key).flatMap {
            try? JSONDecoder().decode(NavigationAction.CodableRepresentation.self, from: $0)
        }
    }
}

struct ContentView: View {
    @State private var saved = StackStore.load()

    var body: some View {
        NKNavigationStack(saved) {
            HomeView()
                .nkNavigationDestination(for: ProfileScene.self) { ProfileView(scene: $0) }
        }
    }
}
```

Read the stored value once, into `@State` as above. The initializer applies the representation again
whenever it receives a different one, so loading it on every update of the view would reset the stack
after each save.

Save when the app leaves the foreground, from a view inside the stack:

```swift
struct SaveStack: ViewModifier {
    @Environment(\.navigationAction) private var navigationAction
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        content.onChange(of: scenePhase) { phase in
            if phase == .background {
                StackStore.save(navigationAction.codable)
            }
        }
    }
}
```

Apply it inside the stack, for example `HomeView().modifier(SaveStack())`.

### What can go wrong

The items are found again by the name of their type. A type that was renamed or moved to another
module since the stack was saved cannot be decoded. Treat the saved value as a convenience that may be
missing after an update of the app, and version the key if the models change.

The representation is the same on every supported OS version, so a stack saved on one can be restored
on another.
