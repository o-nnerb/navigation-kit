// Copyright 2026 Brenno Giovanini de Moura
// SPDX-License-Identifier: MIT

import SwiftUI

/// The items a navigation stack starts with, kept in the form each implementation needs.
struct PendingNavigationItems: Hashable {

    /// The items of the system navigation, from the first one to the one on top.
    let items: [NavigationItem]

    /// The items of the fallback implementation.
    let entries: [NavigationEntry]

    /// The `NavigationPath` of the system navigation. Only built when it is available.
    private let system: Any?

    @available(iOS 16.0, tvOS 16.0, macOS 13.0, *)
    var path: NavigationPath {
        (system as? NavigationPath) ?? NavigationPath()
    }

    init<S: Sequence>(_ sequence: S) where S.Element: Hashable {
        let entries = sequence.map { NavigationEntry($0) }
        self.items = entries.map { .entry($0) }
        self.entries = entries

        if #available(iOS 16.0, tvOS 16.0, macOS 13.0, *) {
            self.system = NavigationPath(sequence)
        } else {
            self.system = nil
        }
    }

    init(_ codableRepresentation: NavigationAction.CodableRepresentation) {
        let entries = NavigationEntryCodec.decode(codableRepresentation.navigationPath) ?? []

        // `hashValue` is different on each launch of the app, so the hashes saved by another launch
        // do not find anything. The decoded items do. When some item cannot be decoded, the names of
        // the types and the saved hashes are all there is.
        let isComplete = entries.count * 2 == codableRepresentation.navigationPath.count

        if isComplete {
            self.items = entries.map { .entry($0) }
        } else {
            // The strings go from the last item to the first one, and the hashes the other way around.
            let strings = codableRepresentation.navigationPath
            let typeNames = stride(from: 0, to: strings.count, by: 2).map { strings[$0] }

            self.items = zip(typeNames.reversed(), codableRepresentation.hashes).map {
                .saved(typeName: $0, hash: $1)
            }
        }

        self.entries = isComplete ? entries : []

        if #available(iOS 16.0, tvOS 16.0, macOS 13.0, *) {
            self.system = NavigationPathCodec.path(from: codableRepresentation.navigationPath)
        } else {
            self.system = nil
        }
    }

    // The stack starts over when these change. Like SwiftUI identity, this goes by hash and not by
    // `==`: a model may hash only what identifies the screen, and a new value for anything else must
    // not drop what was pushed.
    func hash(into hasher: inout Hasher) {
        items.map(\.identity).hash(into: &hasher)
    }

    static func == (_ lhs: Self, _ rhs: Self) -> Bool {
        lhs.items.map(\.identity) == rhs.items.map(\.identity)
    }
}
