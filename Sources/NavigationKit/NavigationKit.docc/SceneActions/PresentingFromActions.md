# Presenting from Actions

Show an alert, a confirmation dialog, a sheet, a popover or a full-screen cover from anywhere in the app.

## Overview

These modifiers handle one action type and own the state of the presentation. The code that wants
something on screen sends an action, and does not know which view presents it. Apply each modifier
once, high enough to stay on screen, and call ``SwiftUICore/View/sceneActionEnabled()`` around it.

### Alerts and confirmation dialogs

``SwiftUICore/View/sceneActionAlert(for:title:actions:message:)`` is described like SwiftUI's `alert`,
with one difference: each closure receives the action that was sent.

```swift
struct Failure: Hashable {
    let message: String
}

RootView()
    .sceneActionAlert(for: Failure.self) { _ in
        Text("Something went wrong")
    } actions: { _ in
        Button("OK") {}
    } message: { failure in
        Text(failure.message)
    }
    .sceneActionEnabled()
```

Any screen below reports with `sceneAction(Failure(message: "No connection"))`. The title is a `Text`,
and the overload without `message` leaves the message out.

``SwiftUICore/View/sceneActionConfirmationDialog(for:titleVisibility:title:actions:message:)`` takes the
same arguments and presents a confirmation dialog instead.

A button can also send an action, so the dialog does not have to know what happens next:

```swift
.sceneActionConfirmationDialog(for: DeleteRequest.self, titleVisibility: .visible) { request in
    Text("Delete \(request.name)?")
} actions: { request in
    Button("Delete", role: .destructive) { sceneAction(DeleteConfirmed(id: request.id)) }
    Button("Cancel", role: .cancel) {}
}
```

where `sceneAction` is the `@Environment(\.sceneAction)` value of the view that applies the modifier.

### Sheets, popovers and covers

These show a screen. They present the view that ``SwiftUICore/View/viewResolver(for:_:)`` has for the
model, so the content has to be registered. See <doc:ViewResolvers>.

```swift
RootView()
    .sceneActionSheet(for: HelpAction.self) { action in
        HelpScene(topic: action.topic)
    }
    .viewResolver(for: HelpScene.self) { HelpView(scene: $0) }
    .sceneActionEnabled()
```

The resolver and the scene have to be applied after the presentation modifier, as above. The other way
around, the modifier does not see them.

The closure turns the action into the model to present. The overloads without it present the action
itself, so a view must be registered for the action type:

```swift
RootView()
    .sceneActionSheet(for: HelpScene.self)
    .viewResolver(for: HelpScene.self) { HelpView(scene: $0) }
    .sceneActionEnabled()
```

The presented view receives the same scene, so it can send actions back to the views that opened it.

### Run code on dismissal

Sheets, popovers and covers take an `onDismiss` closure:

```swift
.sceneActionSheet(for: HelpScene.self, onDismiss: { reload() })
```

### Platform availability

| Modifier | Not available on |
| --- | --- |
| `sceneActionPopover` | tvOS, watchOS |
| `sceneActionFullScreenCover` | macOS |

Alerts, confirmation dialogs and sheets are available on every supported platform. In code shared
between platforms, put the unavailable modifier behind `#if os(...)`.

### Actions that arrive together

Each modifier shows one thing at a time. An action of the same type that arrives while it is presenting
replaces the one it holds, so do not use these modifiers to queue messages.
