// Copyright 2026 Brenno Giovanini de Moura
// SPDX-License-Identifier: MIT

import Foundation

/// Passed to the closure of ``SwiftUICore/View/navigationDestinationTransformer(for:closure:)`` to
/// choose the item that replaces the one given to the ``NavigationAction``.
///
/// The operation is the same one that was requested: if the call was `append(_:)`, the item is
/// appended, and if it was `setItems(_:)`, the items are set.
@MainActor
public struct NavigationDestinationTransformer: Sendable {

    private let state: State

    init(_ action: Action) {
        state = .init(action)
    }

    /// Uses the item in place of the original one.
    ///
    /// When it is not called, the original item is used.
    ///
    /// - Parameter item: The item to use.
    public func callAsFunction<Item: Hashable & Sendable>(_ item: Item) {
        state.send(item)
    }

    /// Uses the `Codable` item in place of the original one.
    ///
    /// Prefer this overload when the stack needs to be saved with ``NavigationAction/codable``.
    ///
    /// - Parameter item: The item to use.
    public func callAsFunction<Item: Hashable & Codable & Sendable>(_ item: Item) {
        state.send(item)
    }

    @discardableResult
    func perform(_ navigationAction: NavigationAction) -> Any? {
        state.perform(navigationAction)
    }

    /// The entries of the items given to a `.setItems` transformer, or `nil` when it was not called.
    func entries(in navigationAction: NavigationAction) -> [NavigationEntry]? {
        state.entries(in: navigationAction)
    }
}

extension NavigationDestinationTransformer {

    @MainActor
    fileprivate class State {

        private var executor: (@MainActor (NavigationAction) -> Any)?

        /// One for each item of `setItems(_:)`, which may be of different types.
        private var replacements = [@MainActor (NavigationAction) -> [NavigationEntry]]()

        private let action: NavigationDestinationTransformer.Action

        init(_ action: NavigationDestinationTransformer.Action) {
            self.action = action
        }

        private func transaction<Item>(
            _ item: Item,
            execute: @escaping @MainActor (NavigationAction, Item) -> Void
        ) {
            executor = {
                execute($0, item)
                return item
            }
        }

        func entries(in navigationAction: NavigationAction) -> [NavigationEntry]? {
            guard !replacements.isEmpty else {
                return nil
            }

            return replacements.flatMap { $0(navigationAction) }
        }

        func perform(_ navigationAction: NavigationAction) -> Any? {
            guard let entries = entries(in: navigationAction) else {
                return executor?(navigationAction)
            }

            navigationAction.setEntries(entries)
            return entries
        }
    }
}

extension NavigationDestinationTransformer.State {

    // The two overloads are needed for the entry to know whether the item is `Codable`. Either way,
    // the transformers above this one apply to the item too.

    private func setItemsTransaction<Item: Hashable & Sendable>(_ item: Item) {
        replacements.append {
            $0.replacement(for: item) ?? [NavigationEntry(item)]
        }
    }

    private func setItemsTransaction<Item: Hashable & Codable & Sendable>(_ item: Item) {
        replacements.append {
            $0.replacement(for: item) ?? [NavigationEntry(item)]
        }
    }

    private func appendTransaction<Item: Hashable & Sendable>(_ item: Item) {
        transaction(item) { $0.append($1) }
    }

    private func appendTransaction<Item: Hashable & Codable & Sendable>(_ item: Item) {
        transaction(item) { $0.append($1) }
    }

    private func removeUntilTransaction<Item: Hashable & Sendable>(_ item: Item) {
        transaction(item) { $0.removeUntil($1) }
    }

    private func removeIncludingTransaction<Item: Hashable & Sendable>(_ item: Item) {
        transaction(item) { $0.removeIncluding($1) }
    }

    private func removeTransaction<Item: Hashable & Sendable>(_ item: Item) {
        transaction(item) { $0.remove($1) }
    }

    private func containsTransaction<Item: Hashable & Sendable>(_ item: Item) {
        transaction(item) { _, _ in }
    }

    func send<Item: Hashable & Sendable>(_ item: Item) {
        switch action {
        case .setItems:
            setItemsTransaction(item)
        case .append:
            appendTransaction(item)
        case .removeUntil:
            removeUntilTransaction(item)
        case .removeIncluding:
            removeIncludingTransaction(item)
        case .remove:
            removeTransaction(item)
        case .contains:
            containsTransaction(item)
        }
    }

    func send<Item: Hashable & Codable & Sendable>(_ item: Item) {
        switch action {
        case .setItems:
            setItemsTransaction(item)
        case .append:
            appendTransaction(item)
        case .removeUntil:
            removeUntilTransaction(item)
        case .removeIncluding:
            removeIncludingTransaction(item)
        case .remove:
            removeTransaction(item)
        case .contains:
            containsTransaction(item)
        }
    }
}

extension NavigationDestinationTransformer {

    enum Action {
        case append
        case setItems
        case removeUntil
        case removeIncluding
        case remove
        case contains
    }
}
