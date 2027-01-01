# Testing and Previews

Preview a view without its neighbors and test what a view model asks for.

## Overview

The views depend on models and on values from the environment, so a preview or a test sets up only
what the screen under it reads.

### Preview a view

A view that reads `navigationAction` needs a stack around it. One that resolves views needs the
registrations, which can be placeholders:

```swift
#Preview {
    NKNavigationStack {
        HomeView()
            .nkNavigationDestination(for: ProfileScene.self) { scene in
                Text("Profile \(scene.userID)")
            }
    }
    .viewResolver(for: LoginScene.self) { _ in Text("Login") }
    .sceneActionEnabled()
}
```

### Test what the view model asks for

A view model that reports through ``SceneTransaction`` can be tested without any view. Create the
iterator before calling the method, because a transaction does not replay past values:

```swift
import Testing

@MainActor
@Test func selectingAUserAsksForTheProfile() async {
    let viewModel = UsersViewModel(UsersScene(organization: "apple"))
    var destinations = viewModel.transaction.values.makeAsyncIterator()

    viewModel.select(User(id: 7))

    guard case .profile(let scene)? = await destinations.next() else {
        Issue.record("Expected the profile")
        return
    }

    #expect(scene.userID == 7)
}
```

The coordinator is then the only part left, and it only translates destinations into calls to
``NavigationAction`` and ``SceneAction``. See <doc:Coordinators>.

### Run a module alone

A module that only imports the shared models can run in a sample app of its own. The sample registers
its resolver, calls ``SwiftUICore/View/sceneActionEnabled()`` and shows its first screen. Actions that
nobody handles are dropped. See <doc:ModularApps>.
