# Split Views

Use a split view whose detail column is a navigation stack.

## Overview

``NKNavigationSplitView`` is the counterpart of `NavigationSplitView`. The detail column is a stack,
so the views inside it read ``NavigationAction`` as usual. The sidebar and the content column are
outside of the stack and must not read `navigationAction`.

Destinations are registered inside the `detail` closure:

```swift
NKNavigationSplitView {
    SidebarView()
} content: {
    FolderList()
} detail: {
    DetailRoot()
        .nkNavigationDestination(for: MessageScene.self) { MessageView(scene: $0) }
}
```

### Drive the detail from the sidebar

A sidebar that changes what the detail shows can send a scene action, which the root of the detail
handles. See <doc:SceneActions>.

```swift
struct SidebarAction: Hashable {
    let folder: String
}

struct MailView: View {
    var body: some View {
        NKNavigationSplitView {
            SidebarView()
        } detail: {
            DetailRoot()
                .nkNavigationDestination(for: FolderScene.self) {
                    FolderView(scene: $0)
                }
        }
        .sceneActionEnabled()
    }
}

struct SidebarView: View {
    @Environment(\.sceneAction) private var sceneAction

    var body: some View {
        List(["Inbox", "Sent", "Archive"], id: \.self) { folder in
            Button(folder) {
                sceneAction(SidebarAction(folder: folder))
            }
        }
    }
}

struct DetailRoot: View {
    @Environment(\.navigationAction) private var navigationAction

    var body: some View {
        Text("Pick a folder")
            .sceneAction(for: SidebarAction.self) { action in
                navigationAction.setItems([FolderScene(name: action.folder)])
            }
    }
}
```

### Control the columns

The initializers with `columnVisibility` take the same `NavigationSplitViewVisibility` binding as
SwiftUI's view. They need iOS 16, tvOS 16 or macOS 13; the other initializers work on every supported
version.

```swift
@State private var columns = NavigationSplitViewVisibility.all

var body: some View {
    NKNavigationSplitView(columnVisibility: $columns) {
        SidebarView()
    } detail: {
        DetailRoot()
    }
}
```
