// Copyright 2026 Brenno Giovanini de Moura
// SPDX-License-Identifier: MIT

import SwiftUI

@available(iOS 16.0, tvOS 16.0, macOS 13.0, *)
@MainActor
final class NavigationState: ObservableObject {

    private var _path = NavigationPath()
    /// One for each item of the path.
    private var items: [NavigationItem] = []
    private var lastPendingItems: PendingNavigationItems?

    private var isLock = false

    var path: NavigationPath {
        get { _path }
        set {
            _path = newValue
            if !isLock {
                objectWillChange.send()
                updateItems()
            }
        }
    }

    init() {}

    subscript(_ pendingItems: PendingNavigationItems?) -> NavigationPath {
        get {
            updatePendingItems(pendingItems)
            return path
        }
        set { path = newValue }
    }

    private func updatePendingItems(_ pendingItems: PendingNavigationItems?) {
        guard lastPendingItems != pendingItems else {
            return
        }

        lastPendingItems = pendingItems
        items = pendingItems?.items ?? []
        _path = pendingItems?.path ?? .init()
    }

    /// Follows a change of the path made by the system: going back removes items from the top, and a
    /// `NavigationLink(value:)` adds one without going through this state.
    private func updateItems() {
        if path.count < items.count {
            items.removeLast(items.count - path.count)
        } else if path.count > items.count {
            items.append(contentsOf: pushedItems(path.count - items.count))
        }
    }

    /// The `count` items on top of the path. The path only gives them back through its
    /// representation, which it has when all of its items are `Codable`.
    private func pushedItems(_ count: Int) -> [NavigationItem] {
        let strings = path.codable.flatMap { NavigationPathCodec.strings(from: $0) } ?? []

        guard strings.count >= count * 2 else {
            return Array(repeating: .unknown, count: count)
        }

        // Each item is a type name and a JSON, and the one on top comes first.
        return (0..<count).reversed().map { index in
            NavigationEntryCodec.decode(Array(strings[index * 2..<index * 2 + 2]))?.first
                .map { .entry($0) } ?? .unknown
        }
    }

    private func index<Item: Hashable>(of item: Item) -> Int? {
        items.firstIndex { $0.matches(item) }
    }
}

// MARK: - NavigationStateProtocol

@available(iOS 16.0, tvOS 16.0, macOS 13.0, *)
extension NavigationState: NavigationStateProtocol {

    func setItems<Item: Hashable>(_ items: [Item]) {
        self.items = items.map { .entry(NavigationEntry($0)) }
        path = .init(items)
    }

    func setItems<Item: Hashable & Codable>(_ items: [Item]) {
        self.items = items.map { .entry(NavigationEntry($0)) }
        path = .init(items)
    }

    func setEntries(_ entries: [NavigationEntry]) {
        items = []
        _path = .init()

        // Each entry appends itself with its own type, so the path is built before it is published.
        isLock = true
        for entry in entries {
            entry.appendToState(self)
        }
        isLock = false

        path = _path
    }

    func append<Item: Hashable>(_ item: Item) {
        items.append(.entry(NavigationEntry(item)))
        path.append(item)
    }

    func append<Item: Hashable & Codable>(_ item: Item) {
        items.append(.entry(NavigationEntry(item)))
        path.append(item)
    }

    func removeIncluding<Item: Hashable>(_ item: Item) {
        guard let index = index(of: item) else {
            return
        }

        let k = path.count - index
        items.removeLast(k)
        path.removeLast(k)
    }

    func removeUntil<Item: Hashable>(_ item: Item) {
        guard let index = index(of: item) else {
            return
        }

        let k = path.count - (index + 1)
        items.removeLast(k)
        path.removeLast(k)
    }

    func remove<Item: Hashable>(_ item: Item) {
        guard let index = index(of: item) else {
            return
        }

        let above = items[(index + 1)...]

        _path.removeLast(path.count - index)
        items.removeLast(items.count - index)

        // The items above the removed one are appended again. The ones that cannot be read back from
        // the path are lost.
        isLock = true
        for case .entry(let entry) in above {
            entry.appendToState(self)
        }
        isLock = false

        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            path = _path
        }
    }

    func removeAll() {
        items = []
        path.removeLast(path.count)
    }

    func removeLast() {
        items.removeLast()
        path.removeLast()
    }

    func removeLast(_ k: Int) {
        items.removeLast(k)
        path.removeLast(k)
    }

    var count: Int {
        path.count
    }

    var codable: NavigationAction.CodableRepresentation? {
        path.codable
            .flatMap { NavigationPathCodec.strings(from: $0) }
            .map {
                .init(
                    navigationPath: $0,
                    hashes: items.map(\.savedHash)
                )
            }
    }

    func contains<Item: Hashable>(_ item: Item) -> Bool {
        index(of: item) != nil
    }
}
