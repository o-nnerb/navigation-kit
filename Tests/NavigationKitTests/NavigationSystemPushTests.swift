// Copyright 2026 Brenno Giovanini de Moura
// SPDX-License-Identifier: MIT

import SwiftUI
import Testing

@testable import NavigationKit

/// The system changes the path by itself, for example for a `NavigationLink(value:)`.
@MainActor
@Suite struct NavigationSystemPushTests {

    /// What the binding of the stack does when a `NavigationLink(value:)` is followed.
    @available(iOS 16.0, tvOS 16.0, macOS 13.0, *)
    private func push<Item: Hashable>(_ item: Item, into state: NavigationState) {
        var path = state.path
        path.append(item)
        state[nil] = path
    }

    @available(iOS 16.0, tvOS 16.0, macOS 13.0, *)
    private func push<Item: Hashable & Codable>(_ item: Item, into state: NavigationState) {
        var path = state.path
        path.append(item)
        state[nil] = path
    }

    struct Linked: Hashable, Codable, Sendable {
        let id: Int
    }

    struct Opaque: Hashable, Sendable {
        let id: Int
    }

    /// The items of the stack, from the first one to the one on top.
    @available(iOS 16.0, tvOS 16.0, macOS 13.0, *)
    private func items(of state: NavigationState) throws -> [AnyHashable] {
        let representation = try #require(state.codable)
        let entries = try #require(NavigationEntryCodec.decode(representation.navigationPath))
        #expect(representation.hashes == entries.map(\.hash))
        return entries.map(\.value)
    }

    @available(iOS 16.0, tvOS 16.0, macOS 13.0, *)
    @Test func state_whenTheSystemPushesCodableItems_shouldKnowThem() async throws {
        // Given
        let state = NavigationState()
        state.append(1)

        // When
        var path = state.path
        path.append(Linked(id: 2))
        path.append("three")
        state[nil] = path

        // Then
        #expect(state.count == 3)
        #expect(state.contains(Linked(id: 2)))
        #expect(state.contains("three"))
        #expect(try items(of: state) == [AnyHashable(1), AnyHashable(Linked(id: 2)), AnyHashable("three")])
    }

    @available(iOS 16.0, tvOS 16.0, macOS 13.0, *)
    @Test func remove_whenTheItemsWereLinked_shouldKeepTheOthers() async throws {
        // Given
        let state = NavigationState()
        state.append(1)
        push(Linked(id: 2), into: state)
        push(Linked(id: 3), into: state)

        // When
        state.remove(Linked(id: 2))

        // Then
        #expect(try items(of: state) == [AnyHashable(1), AnyHashable(Linked(id: 3))])
    }

    @available(iOS 16.0, tvOS 16.0, macOS 13.0, *)
    @Test func state_whenALinkedItemCannotBeReadBack_shouldKeepTheStackUsable() async throws {
        // Given
        let state = NavigationState()
        state.append(1)
        state.append(2)
        push(Opaque(id: 3), into: state)

        // Then
        #expect(state.count == 3)
        #expect(state.codable == nil)
        #expect(!state.contains(Opaque(id: 3)))
        #expect(state.contains(2))

        // When
        state.removeUntil(2)

        // Then
        #expect(try items(of: state) == [AnyHashable(1), AnyHashable(2)])

        // When
        push(Opaque(id: 3), into: state)
        state.removeLast()
        push(Opaque(id: 3), into: state)
        state.removeIncluding(2)

        // Then
        #expect(try items(of: state) == [AnyHashable(1)])
    }

    @available(iOS 16.0, tvOS 16.0, macOS 13.0, *)
    @Test func remove_whenALinkedItemIsBelow_shouldKeepIt() async throws {
        // Given
        let state = NavigationState()
        push(Opaque(id: 1), into: state)
        state.append(2)
        state.append(3)

        // When
        state.remove(2)

        // Then
        #expect(state.count == 2)
        #expect(state.contains(3))
        #expect(!state.contains(2))
    }

    @available(iOS 16.0, tvOS 16.0, macOS 13.0, *)
    @Test func remove_whenALinkedItemThatCannotBeReadBackIsAbove_shouldLoseIt() async throws {
        // Given
        let state = NavigationState()
        state.append(1)
        state.append(2)
        push(Opaque(id: 3), into: state)

        // When
        state.remove(1)

        // Then
        #expect(state.count == 1)
        #expect(state.contains(2))
    }

    @available(iOS 16.0, tvOS 16.0, macOS 13.0, *)
    @Test func state_whenTheSystemGoesBack_shouldForgetTheItemsRemoved() async throws {
        // Given
        let state = NavigationState()
        state.setItems([1, 2, 3])

        // When
        var path = state.path
        path.removeLast(2)
        state[nil] = path

        // Then
        #expect(state.count == 1)
        #expect(!state.contains(2))
    }
}
