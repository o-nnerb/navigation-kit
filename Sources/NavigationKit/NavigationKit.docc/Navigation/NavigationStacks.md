# Navigation Stacks

Push, replace and pop the screens of a stack from any view inside it.

## Overview

``NKNavigationStack`` keeps the items of the stack and hands the views a ``NavigationAction`` to change
them. This article covers what that action can do beyond `append(_:)`. The setup is in
<doc:GettingStarted>.

Read the action from the environment only in views that are inside a stack. Outside of one, such as in
the sidebar of a split view, reading `navigationAction` stops the program.

Items are compared by their type and `==`. Two equal items of the same type are the same item for the
operations below, and the first one in the stack is the one found. Items of different types never
match, even when their properties are the same.

### Push and replace

`append(_:)` pushes one item. `setItems(_:)` replaces the whole stack, which is how a deep link is
opened: list the screens from the first to the last and set them at once. The last item is the one on
top.

The items of one call have to be of the same type, so a path through several screens is usually
described with an enum, registered as a destination like any other type:

```swift
enum OrdersRoute: Hashable {
    case list
    case detail(Int)
}

content
    .nkNavigationDestination(for: OrdersRoute.self) { route in
        switch route {
        case .list:
            OrdersView()
        case .detail(let id):
            OrderView(id: id)
        }
    }

func open(_ link: DeepLink) {
    switch link {
    case .order(let id):
        navigationAction.setItems([OrdersRoute.list, .detail(id)])
    }
}
```

When the screens are different types, clear the stack and push them in order instead:

```swift
navigationAction.removeAll()
navigationAction.append(OrdersScene())
navigationAction.append(OrderScene(id: id))
```

### Go back

Pick the operation by what should be left in the stack. Each line below starts from the same stack:

```swift
// Stack: Cart, Address, Payment, Receipt

navigationAction.removeLast()                 // Cart, Address, Payment
navigationAction.removeLast(2)                // Cart, Address
navigationAction.removeUntil(CartScene())     // Cart
navigationAction.removeIncluding(CartScene()) // empty
navigationAction.remove(AddressScene())       // Cart, Payment, Receipt
navigationAction.removeAll()                  // empty
```

`removeUntil(_:)` goes back to an item and keeps it. `removeIncluding(_:)` removes it too, which
is the one to use to leave a flow and return to the screen that started it. `remove(_:)` takes an item
out of the middle without touching the ones around it, for example a screen that should not be
reachable by going back. When the item is not in the stack, these three do nothing.

``NavigationAction/count`` and ``NavigationAction/contains(_:)`` tell what is in the stack, for when
the answer decides what to do:

```swift
if navigationAction.contains(LoginScene()) {
    navigationAction.removeIncluding(LoginScene())
}
```

### Items pushed by a NavigationLink

On iOS 16, tvOS 16, macOS 13 and later, `NavigationLink(value:)` inside the stack pushes an item
without going through ``NavigationAction``, so destination transformers do not apply to it. The stack
reads that item back only when all of these are true:

- Every item in the stack is `Codable`.
- The type of the linked item is not `private`, local to a function or generic.
- The stack did not start with items, as in `NKNavigationStack([item])`. Starting empty or from a
  saved representation is fine.

Otherwise the linked screen still counts and can be popped, but:

- ``NavigationAction/contains(_:)`` is `false` for it, and `removeUntil(_:)` and
  `removeIncluding(_:)` cannot be given it.
- `remove(_:)` of an item below it also removes it, because it cannot be pushed again.

Use ``NavigationAction/append(_:)-6tvsz`` when the code needs to find the item later. The stack used before
iOS 16 does not support `NavigationLink(value:)`.

### Related

<doc:DestinationTransformers> lets the code that navigates use a different type from the one a
destination was registered for. <doc:SavingAndRestoring> keeps the stack across launches, and
<doc:SplitViews> puts it in the detail column of a split view.
