// Copyright 2026 Brenno Giovanini de Moura
// SPDX-License-Identifier: MIT

import Testing

@testable import NavigationKit

// swiftlint:disable type_name
@MainActor
@Suite struct NavigationDestinationTransformerModifierTests {

    let navigationAction = NavigationAction(FallbackNavigationState())

    @Test func modifier_whenAppendString_shouldContainsString() async throws {
        // Given
        let value = 1

        let engine = NavigationDestinationTransformerModifier<String>.Engine(
            navigationAction: navigationAction,
            closure: { transformer, value in
                if let integer = Int(value) {
                    transformer(integer)
                }
            }
        )

        // When
        let navigationAction = engine.build()
        navigationAction.append("\(value)")

        // Then
        #expect(navigationAction.contains("\(value)"))
    }

    @Test func modifier_whenAppendString_shouldBeInt() async throws {
        // Given
        let value = 1

        let engine = NavigationDestinationTransformerModifier<String>.Engine(
            navigationAction: navigationAction,
            closure: { transformer, value in
                if let integer = Int(value) {
                    transformer(integer)
                }
            }
        )

        // When
        let navigationAction = engine.build()
        navigationAction.append("\(value)")

        // Then
        #expect(navigationAction.contains(value))
    }

    @Test func modifier_whenAppendString_shouldNotContainsOtherValue() async throws {
        // Given
        let value = 1

        let engine = NavigationDestinationTransformerModifier<String>.Engine(
            navigationAction: navigationAction,
            closure: { transformer, value in
                if let integer = Int(value) {
                    transformer(integer)
                }
            }
        )

        // When
        let navigationAction = engine.build()
        navigationAction.append("\(value)")

        // Then
        #expect(!navigationAction.contains(value + 1))
    }

    private func makeEngine() -> NavigationDestinationTransformerModifier<String>.Engine {
        .init(
            navigationAction: navigationAction,
            closure: { transformer, value in
                if let integer = Int(value) {
                    transformer(integer)
                }
            }
        )
    }

    @Test func modifier_whenSetItems_shouldTransformEachOne() async throws {
        // Given
        let navigationAction = makeEngine().build()

        // When
        navigationAction.setItems(["1", "2", "3"])

        // Then
        #expect(navigationAction.count == 3)
        #expect(navigationAction.contains(1))
        #expect(navigationAction.contains(2))
        #expect(navigationAction.contains(3))
    }

    @Test func modifier_whenRemoveUntil_shouldKeepTheTransformedItem() async throws {
        // Given
        let navigationAction = makeEngine().build()
        navigationAction.setItems(["1", "2", "3"])

        // When
        navigationAction.removeUntil("2")

        // Then
        #expect(navigationAction.count == 2)
        #expect(navigationAction.contains(2))
        #expect(!navigationAction.contains(3))
    }

    @Test func modifier_whenRemoveIncluding_shouldRemoveTheTransformedItem() async throws {
        // Given
        let navigationAction = makeEngine().build()
        navigationAction.setItems(["1", "2", "3"])

        // When
        navigationAction.removeIncluding("2")

        // Then
        #expect(navigationAction.count == 1)
        #expect(navigationAction.contains(1))
        #expect(!navigationAction.contains(2))
    }

    @Test func modifier_whenRemove_shouldRemoveOnlyTheTransformedItem() async throws {
        // Given
        let navigationAction = makeEngine().build()
        navigationAction.setItems(["1", "2", "3"])

        // When
        navigationAction.remove("2")

        // Then
        #expect(navigationAction.count == 2)
        #expect(navigationAction.contains(1))
        #expect(!navigationAction.contains(2))
        #expect(navigationAction.contains(3))
    }

    @Test func modifier_whenClosureDoesNotTransform_shouldKeepTheItemAsItCame() async throws {
        // Given
        let navigationAction = makeEngine().build()

        // When
        navigationAction.append("not a number")

        // Then
        #expect(navigationAction.contains("not a number"))
        #expect(navigationAction.count == 1)
    }
}

/// `setItems(_:)` with a transformer that turns the items into different types, on both backends.
@MainActor
@Suite struct NavigationDestinationTransformerSetItemsTests {

    enum Scene: Hashable, Codable {
        case a(Int)
        case b(Int)
        case untouched(Int)
    }

    struct PA: Hashable, Codable {
        let value: Int
    }

    struct PB: Hashable, Codable {
        let value: Int
    }

    struct NotCodable: Hashable {
        let value: Int
    }

    private func transform(
        _ navigationAction: NavigationAction
    ) -> NavigationAction {
        NavigationDestinationTransformerModifier<Scene>.Engine(
            navigationAction: navigationAction,
            closure: { transformer, scene in
                switch scene {
                case .a(let value):
                    transformer(PA(value: value))
                case .b(let value):
                    transformer(PB(value: value))
                case .untouched:
                    break
                }
            }
        )
        .build()
    }

    private let scenes: [Scene] = [.a(1), .b(2), .untouched(3), .a(4), .a(5)]

    private let expected: [AnyHashable] = [
        PA(value: 1), PB(value: 2), Scene.untouched(3), PA(value: 4), PA(value: 5),
    ]

    @Test func setItems_whenTypesDiffer_shouldKeepEveryItemInOrder() async throws {
        // Given
        let state = NavigationStateMock()

        // When
        transform(.init(state)).setItems(scenes)

        // Then
        #expect(state.stack == expected)
    }

    @Test(arguments: NavigationStateHarness.all)
    func setItems_whenTypesDiffer_shouldReachTheStack(_ harness: NavigationStateHarness) async throws {
        // Given
        let state = harness.makeState()
        let navigationAction = transform(.init(state))
        navigationAction.append(0)

        // When
        navigationAction.setItems(scenes)

        // Then
        #expect(state.count == 5)
        #expect(!state.contains(0))
        #expect(state.contains(PA(value: 1)))
        #expect(state.contains(PB(value: 2)))
        #expect(state.contains(Scene.untouched(3)))

        state.removeUntil(PB(value: 2))
        #expect(state.count == 2)
        #expect(state.contains(PA(value: 1)))
    }

    @Test(arguments: NavigationStateHarness.all)
    func setItems_whenAllCodable_shouldBeCodableInOrder(_ harness: NavigationStateHarness) async throws {
        // Given
        let state = harness.makeState()

        // When
        transform(.init(state)).setItems(scenes)
        let representation = try #require(state.codable)

        // Then
        let entries = try #require(NavigationEntryCodec.decode(representation.navigationPath))
        #expect(entries.map(\.value) == expected)
    }

    @Test(arguments: NavigationStateHarness.all)
    func setItems_whenRemovingAfterwards_shouldRebuildTheStack(_ harness: NavigationStateHarness) async throws {
        // Given
        let state = harness.makeState()
        transform(.init(state)).setItems(scenes)

        // When
        state.remove(PB(value: 2))
        let representation = try #require(state.codable)

        // Then
        let entries = try #require(NavigationEntryCodec.decode(representation.navigationPath))
        #expect(
            entries.map(\.value) == [PA(value: 1), Scene.untouched(3), PA(value: 4), PA(value: 5)] as [AnyHashable]
        )
    }

    @Test(arguments: NavigationStateHarness.all)
    func setItems_whenOneIsNotCodable_shouldNotBeCodable(_ harness: NavigationStateHarness) async throws {
        // Given
        let state = harness.makeState()
        let navigationAction = NavigationDestinationTransformerModifier<Int>.Engine(
            navigationAction: .init(state),
            closure: { transformer, value in
                if value == 2 {
                    transformer(NotCodable(value: value))
                }
            }
        )
        .build()

        // When
        navigationAction.setItems([1, 2, 3])

        // Then
        #expect(state.count == 3)
        #expect(state.contains(NotCodable(value: 2)))
        #expect(state.codable == nil)
    }

    @Test func setItems_whenTransformersAreNested_shouldApplyTheOuterOneToEachItem() async throws {
        // Given
        let state = NavigationStateMock()
        let outer = NavigationDestinationTransformerModifier<PA>.Engine(
            navigationAction: .init(state),
            closure: { transformer, item in
                transformer("PA \(item.value)")
            }
        )
        .build()

        // When
        transform(outer).setItems([Scene.a(1), .b(2), .a(3)])

        // Then
        #expect(state.stack == ["PA 1", PB(value: 2), "PA 3"] as [AnyHashable])
    }
}
