# Screen Lifecycle

Let a view model know when its screen is visible and react to it.

## Overview

A view model often needs to load when the screen is shown and stop when it is not. ``ViewState`` says
which of the two it is, as `.active` or `.inactive`, and does not depend on SwiftUI.

### Write to the view model

``SwiftUICore/View/viewState(_:keyPath:)`` writes `.active` to a property of the view model when the
view appears and `.inactive` when it disappears. It writes again if the view receives another object.

```swift
@MainActor
final class UsersViewModel: ObservableObject {
    var viewState: ViewState = .inactive {
        didSet {
            if viewState == .active {
                Task { await load() }
            }
        }
    }
    // ...
}

UsersView(viewModel: viewModel)
    .viewState(viewModel, keyPath: \.viewState)
```

The object can be an `ObservableObject` or an `@Observable` type. It only has to be a class.

### Write to a binding

``SwiftUICore/View/viewState(_:)`` writes to a binding, for a view that keeps the value itself:

```swift
@State private var viewState = ViewState.inactive

var body: some View {
    List(items) { Text($0.name) }
        .viewState($viewState)
}
```

### Appearing is not being created

The state follows `onAppear` and `onDisappear`. A screen covered by another one in the stack becomes
`.inactive` and becomes `.active` again when the user goes back, while its view model is the same
object, kept by ``ObjectConnection``. Guard work that must run once:

```swift
if viewState == .active, users.isEmpty {
    Task { await load() }
}
```

Scene action handlers do not follow this cycle: they keep listening while the view is covered. See
<doc:SceneActions>.
