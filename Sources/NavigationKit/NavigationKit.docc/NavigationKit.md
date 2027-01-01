# ``NavigationKit``

Move between SwiftUI screens, and send actions across a view hierarchy, without the views knowing about each other.

## Overview

In plain SwiftUI a view that pushes another screen has to know which screen that is, and usually
how it is built. That coupling gets in the way as soon as the app is split in modules or when the
same screen is reached from more than one place.

NavigationKit puts the stack, the lookup of views and the communication between screens in the
environment. A view asks for what it needs and the code that sets up the hierarchy decides the rest:

- ``NKNavigationStack`` and ``NKNavigationSplitView`` own the stack. The views push and pop through
  ``NavigationAction`` instead of a `NavigationPath` binding.
- ``ViewResolver`` builds the view for a model, so a screen can show another one given only its model.
- ``SceneAction`` sends an action to whoever handles it, wherever that is in the hierarchy.
- ``ObjectConnection`` creates the view model of a screen, which is what a coordinator needs to
  react to the model and navigate.

It runs on iOS 15, tvOS 15, macOS 12, watchOS 9 and visionOS 1. On the versions without
`NavigationStack` an equivalent implementation is used, with the same API.

Start with <doc:GettingStarted>, then read <doc:CoreConcepts>.

## Topics

### Essentials

- <doc:GettingStarted>
- <doc:CoreConcepts>

### Navigating the stack

- <doc:NavigationStacks>
- <doc:DestinationTransformers>
- <doc:SavingAndRestoring>
- <doc:SplitViews>

### Showing screens that are not pushed

- <doc:ViewResolvers>
- <doc:PresentingFromActions>

### Talking between screens

- <doc:SceneActions>
- <doc:ReturningResults>

### Building a screen

- <doc:Coordinators>
- <doc:ScreenLifecycle>
- <doc:TestingAndPreviews>

### Organizing an app

- <doc:ModularApps>

### Platforms, versions and problems

- <doc:SupportingEarlierOSVersions>
- <doc:MigratingToVersion2>
- <doc:Troubleshooting>

### Stack API

- ``NKNavigationStack``
- ``NKNavigationSplitView``
- ``NavigationAction``
- ``NavigationAction/CodableRepresentation``
- ``SwiftUICore/EnvironmentValues/navigationAction``
- ``SwiftUICore/View/nkNavigationDestination(for:destination:)``
- ``NavigationDestinationTransformer``
- ``SwiftUICore/View/navigationDestinationTransformer(for:closure:)``

### View resolution API

- ``ViewResolver``
- ``SwiftUICore/EnvironmentValues/viewResolver``
- ``SwiftUICore/View/viewResolver(for:_:)``

### Scene action API

- ``SceneAction``
- ``SwiftUICore/EnvironmentValues/sceneAction``
- ``SwiftUICore/View/sceneActionEnabled()``
- ``SwiftUICore/View/sceneAction(for:perform:)``
- ``SceneActionTransformer``
- ``SwiftUICore/View/sceneActionTransformer(for:_:)``

### Presentation API

- ``SwiftUICore/View/sceneActionSheet(for:onDismiss:reducer:)``
- ``SwiftUICore/View/sceneActionSheet(for:onDismiss:)``
- ``SwiftUICore/View/sceneActionPopover(for:attachmentAnchor:arrowEdge:onDismiss:reducer:)``
- ``SwiftUICore/View/sceneActionPopover(for:attachmentAnchor:arrowEdge:onDismiss:)``
- ``SwiftUICore/View/sceneActionFullScreenCover(for:onDismiss:reducer:)``
- ``SwiftUICore/View/sceneActionFullScreenCover(for:onDismiss:)``
- ``SwiftUICore/View/sceneActionAlert(for:title:actions:message:)``
- ``SwiftUICore/View/sceneActionAlert(for:title:actions:)``
- ``SwiftUICore/View/sceneActionConfirmationDialog(for:titleVisibility:title:actions:message:)``
- ``SwiftUICore/View/sceneActionConfirmationDialog(for:titleVisibility:title:actions:)``

### Screen API

- ``ObjectConnection``
- ``SceneTransaction``
- ``ViewState``
- ``SwiftUICore/View/viewState(_:)``
- ``SwiftUICore/View/viewState(_:keyPath:)``
- ``Closure``
