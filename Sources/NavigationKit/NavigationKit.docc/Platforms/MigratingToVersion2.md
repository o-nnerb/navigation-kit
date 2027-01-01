# Migrating to Version 2

Update an app from NavigationKit 1.0 to 2.x.

## Overview

The change that breaks source code is in ``SceneTransaction``, which no longer uses Combine. The rest
of the API of 1.0 is unchanged.

### Requirements

Version 2 needs Swift 6.4 or later and depends on
[swift-async-stream](https://github.com/o-nnerb/swift-async-stream), which Swift Package Manager
resolves for you.

### Replace publisher with values

`SceneTransaction.publisher` was removed. Iterate ``SceneTransaction/values`` from the view's `task`:

```swift
// 1.0
.onReceive(viewModel.transaction.publisher) { destination in
    open(destination)
}

// 2.x
.task {
    for await destination in viewModel.transaction.values {
        open(destination)
    }
}
```

Three things behave differently:

- `Destination` has to be `Sendable`.
- Delivery is asynchronous. With Combine the subscriber ran before the call returned.
- The `task` is cancelled when the view disappears, and what is triggered while nobody iterates is
  dropped.

### What 2.1 added

Version 2.1 added support for iOS 15, tvOS 15 and macOS 12. If you support them, register destinations
with ``SwiftUICore/View/nkNavigationDestination(for:destination:)``. See
<doc:SupportingEarlierOSVersions>.
