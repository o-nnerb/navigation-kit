# Returning Results to the Caller

Let a screen answer the screen that opened it without knowing what that screen is.

## Overview

A picker is opened from a form, the user chooses a value and the form needs it. The picker should not
import the form. There are two ways to close the loop, and they differ in who receives the answer.

### Send a scene action

An action reaches every handler of its type. Use it when the answer matters to the app, not only to one
screen, such as a finished login:

```swift
struct CountryPicked: Hashable {
    let code: String
}

// In the picker
sceneAction(CountryPicked(code: code))
navigationAction.removeLast()

// In the form
.sceneAction(for: CountryPicked.self) { action in
    country = action.code
}
```

The form keeps listening while the picker covers it. See <doc:SceneActions>.

### Carry a Closure in the model

When only the caller may receive the answer, put a callback in the model of the screen. Swift closures
are not `Hashable`, so wrap it in ``Closure``:

```swift
struct CountryPickerScene: Hashable, @unchecked Sendable {
    let onPick: Closure<String, Void>
}

// In the form
navigationAction.append(
    CountryPickerScene(onPick: .closure { country = $0 })
)

// In the picker
Button("Brazil") {
    scene.onPick("BR")
    navigationAction.removeLast()
}
```

The stack only takes `Sendable` items, and ``Closure`` is not `Sendable`, so the model declares
`@unchecked Sendable`. The compiler stops checking that type. It is safe here because the closure is
created and called from views, on the main actor; do not hand the model to other threads.

A ``Closure`` is equal only to copies of itself, and every call to `closure(_:)` makes a new one. Keep
the model that was pushed if you need to find the screen again with `contains(_:)` or the removal
operations. The same applies to ``ObjectConnection``: a model rebuilt on every update of the parent is
a new input and creates a new view model.

A model with a closure cannot be `Codable`, so a stack that contains it cannot be saved. See
<doc:SavingAndRestoring>.

### Several values

For a callback with several parameters, make the input a tuple and call it with the arguments directly,
up to eight:

```swift
let onPick: Closure<(String, Int), Void> = .closure { code, index in
    print(code, index)
}

onPick("BR", 3)
```
