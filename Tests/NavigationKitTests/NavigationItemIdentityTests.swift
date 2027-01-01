// Copyright 2026 Brenno Giovanini de Moura
// SPDX-License-Identifier: MIT

import SwiftUI
import Testing

@testable import NavigationKit

/// Items of different types have the same `hashValue` when their fields are equal, and must still be
/// told apart.
@MainActor
@Suite struct NavigationItemIdentityTests {

    struct UserScene: Hashable, Codable, Sendable {
        let id: Int
    }

    struct PostScene: Hashable, Codable, Sendable {
        let id: Int
    }

    private static func user(_ id: Int) -> NavigationEntry {
        NavigationEntry(UserScene(id: id))
    }

    private static func post(_ id: Int) -> NavigationEntry {
        NavigationEntry(PostScene(id: id))
    }

    private var mixed: [NavigationEntry] {
        [Self.user(1), Self.post(1), Self.user(2)]
    }

    /// The items of the stack, from the first one to the one on top.
    private func items(of state: NavigationStateProtocol) throws -> [AnyHashable] {
        let representation = try #require(state.codable)
        let entries = try #require(NavigationEntryCodec.decode(representation.navigationPath))
        #expect(representation.hashes == entries.map(\.hash))
        return entries.map(\.value)
    }

    private func values(_ entries: NavigationEntry...) -> [AnyHashable] {
        entries.map(\.value)
    }

    @Test func entry_whenTypesDiffer_shouldNotMatch() async throws {
        #expect(UserScene(id: 5).hashValue == PostScene(id: 5).hashValue)
        #expect(!Self.user(5).matches(PostScene(id: 5)))
        #expect(!NavigationEntry(1).matches(Int8(1)))
        #expect(Self.user(5).matches(UserScene(id: 5)))
    }

    @Test(arguments: NavigationStateHarness.all)
    func contains_whenOnlyAnotherTypeIsInTheStack_shouldBeFalse(_ harness: NavigationStateHarness) async throws {
        // Given
        let state = harness.makeState()

        // When
        state.append(UserScene(id: 5))

        // Then
        #expect(state.contains(UserScene(id: 5)))
        #expect(!state.contains(PostScene(id: 5)))
    }

    @Test(arguments: NavigationStateHarness.all)
    func remove_whenTypesAreMixed_shouldRemoveTheItemOfItsType(_ harness: NavigationStateHarness) async throws {
        // Given
        let state = harness.makeState()
        state.setEntries(mixed)

        // When
        state.remove(UserScene(id: 2))

        // Then
        #expect(try items(of: state) == values(Self.user(1), Self.post(1)))

        // When
        state.remove(PostScene(id: 1))

        // Then
        #expect(try items(of: state) == values(Self.user(1)))
    }

    @Test(arguments: NavigationStateHarness.all)
    func remove_whenItemIsInTheMiddle_shouldKeepTheOtherTypes(_ harness: NavigationStateHarness) async throws {
        // Given
        let state = harness.makeState()
        state.setEntries(mixed)

        // When
        state.remove(PostScene(id: 1))

        // Then
        #expect(try items(of: state) == values(Self.user(1), Self.user(2)))
    }

    @Test(arguments: NavigationStateHarness.all)
    func removeUntil_whenTypesAreMixed_shouldStopAtTheItemOfItsType(
        _ harness: NavigationStateHarness
    ) async throws {
        // Given
        let state = harness.makeState()
        state.setEntries(mixed)

        // When
        state.removeUntil(PostScene(id: 1))

        // Then
        #expect(try items(of: state) == values(Self.user(1), Self.post(1)))
    }

    @Test(arguments: NavigationStateHarness.all)
    func removeIncluding_whenTypesAreMixed_shouldStartAtTheItemOfItsType(
        _ harness: NavigationStateHarness
    ) async throws {
        // Given
        let state = harness.makeState()
        state.setEntries(mixed)

        // When
        state.removeIncluding(PostScene(id: 1))

        // Then
        #expect(try items(of: state) == values(Self.user(1)))
    }

    @Test(arguments: NavigationStateHarness.all)
    func remove_whenItemIsDuplicated_shouldRemoveOnlyTheFirst(_ harness: NavigationStateHarness) async throws {
        // Given
        let state = harness.makeState()
        state.setEntries([Self.user(1), Self.user(1), Self.user(2)])

        // When
        state.remove(UserScene(id: 1))

        // Then
        #expect(try items(of: state) == values(Self.user(1), Self.user(2)))
    }

    @Test(arguments: NavigationStateHarness.all)
    func remove_whenRestored_shouldRemoveTheItemOfItsType(_ harness: NavigationStateHarness) async throws {
        // Given
        let saved = harness.makeState()
        saved.setEntries(mixed)
        let data = try JSONEncoder().encode(try #require(saved.codable))

        let state = harness.makeState()
        harness.apply(
            PendingNavigationItems(
                try JSONDecoder().decode(NavigationAction.CodableRepresentation.self, from: data)
            ),
            state
        )

        // When
        state.remove(PostScene(id: 1))

        // Then
        #expect(try items(of: state) == values(Self.user(1), Self.user(2)))
    }

    @Test(arguments: NavigationStateHarness.all)
    func apply_whenOnlyTheTypesChange_shouldReplaceTheStack(_ harness: NavigationStateHarness) async throws {
        // Given
        let state = harness.makeState()
        harness.apply(PendingNavigationItems([UserScene(id: 1)]), state)

        // When
        harness.apply(PendingNavigationItems([PostScene(id: 1)]), state)

        // Then
        #expect(state.contains(PostScene(id: 1)))
        #expect(!state.contains(UserScene(id: 1)))
    }

    /// Hashes only what identifies the screen, and compares everything.
    struct Detail: Hashable, Sendable {
        let id: Int
        let title: String

        func hash(into hasher: inout Hasher) {
            hasher.combine(id)
        }
    }

    /// An item that is not equal to itself.
    struct Measure: Hashable, Sendable {
        let value: Double
    }

    @Test(arguments: NavigationStateHarness.all)
    func apply_whenTheItemsKeepTheirHash_shouldKeepTheStack(_ harness: NavigationStateHarness) async throws {
        // Given
        let state = harness.makeState()
        harness.apply(PendingNavigationItems([Detail(id: 1, title: "Old")]), state)
        state.append(UserScene(id: 1))

        // When
        harness.apply(PendingNavigationItems([Detail(id: 1, title: "New")]), state)

        // Then
        #expect(state.count == 2)
    }

    @Test(arguments: NavigationStateHarness.all)
    func apply_whenAnItemIsNotEqualToItself_shouldKeepTheStack(_ harness: NavigationStateHarness) async throws {
        // Given
        let state = harness.makeState()
        let items = [Measure(value: .nan)]
        harness.apply(PendingNavigationItems(items), state)
        state.append(UserScene(id: 1))

        // When
        harness.apply(PendingNavigationItems(items), state)

        // Then
        #expect(state.count == 2)
    }

    @Test func pendingItems_whenItemsCannotBeDecoded_shouldMatchByTypeNameAndSavedHash() async throws {
        // Given
        let pending = PendingNavigationItems(
            NavigationAction.CodableRepresentation(
                navigationPath: [
                    "NavigationKit.DoesNotExist", "1",
                    _typeName(UserScene.self, qualified: true), #"{"id":5}"#,
                ],
                hashes: [UserScene(id: 5).hashValue, 42]
            )
        )

        // Then
        let bottom = try #require(pending.items.first)
        #expect(bottom.matches(UserScene(id: 5)))
        #expect(!bottom.matches(PostScene(id: 5)))
        #expect(pending.items.map(\.savedHash) == [UserScene(id: 5).hashValue, 42])
    }
}
