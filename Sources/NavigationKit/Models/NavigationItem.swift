// Copyright 2026 Brenno Giovanini de Moura
// SPDX-License-Identifier: MIT

/// What `NavigationState` knows about each position of its `NavigationPath`, which cannot be read
/// back item by item.
enum NavigationItem {

    /// An item that can be compared and appended again.
    case entry(NavigationEntry)

    /// An item of a saved representation that could not be decoded: only the name of its type and
    /// the saved hash are known.
    case saved(typeName: String, hash: Int)

    /// An item the system added to the path, which cannot be read back from it. It matches nothing
    /// and cannot be appended again.
    case unknown

    /// The type and the hash of an item, which tell whether the items a stack starts with changed.
    struct Identity: Hashable {
        let typeName: String
        let hash: Int
    }

    var identity: Identity {
        switch self {
        case .entry(let entry):
            return Identity(typeName: _typeName(type(of: entry.value.base), qualified: true), hash: entry.hash)
        case .saved(let typeName, let hash):
            return Identity(typeName: typeName, hash: hash)
        case .unknown:
            return Identity(typeName: "", hash: 0)
        }
    }

    var savedHash: Int {
        switch self {
        case .entry(let entry):
            return entry.hash
        case .saved(_, let hash):
            return hash
        case .unknown:
            return 0
        }
    }

    func matches<Item: Hashable>(_ item: Item) -> Bool {
        switch self {
        case .entry(let entry):
            return entry.matches(item)
        case .saved(let typeName, let hash):
            let item = AnyHashable(item)
            return hash == item.hashValue && typeName == _typeName(type(of: item.base), qualified: true)
        case .unknown:
            return false
        }
    }
}
