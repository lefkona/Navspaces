import Foundation

/// The order of the logical spaces' tiles, chosen by the user.
///
/// Mission Control's order must not move the tiles, so the order is stored in
/// the app's own preferences: one order key per logical space
/// (`LogicalSpaces.Column.orderKey`), first tile first. A logical space the list
/// doesn't have yet goes at the end; a renamed one keeps its place; the
/// Manage window swaps two. Entries of logical spaces that are gone stay (an
/// unplugged display's names come back in place) and are skipped when sorting.
///
/// Stored as a plain `[String]`. Everything read back is re-validated, because
/// the file can be edited by anything running as the user.
public struct TileOrder: Equatable, Sendable {
    /// At most this many entries are kept, so the file can't grow forever.
    public static let maxEntries = 256
    /// Longer keys are ignored (real keys are much shorter).
    public static let maxKeyLength = 200

    /// A logical space as the order sees it.
    public struct Entry: Equatable, Sendable {
        public let orderKey: String
        /// Its Spaces' ids (`Space.managedID`). Neither a rename nor a Mission
        /// Control reorder changes them (a first desktop's name key, which
        /// follows its position, does), so they tell which old entry a logical
        /// space with a new order key was. Compared only with the previous
        /// refresh, within which macOS keeps the ids.
        public let spaces: Set<UInt64>

        public init(orderKey: String, spaces: Set<UInt64>) {
            self.orderKey = orderKey
            self.spaces = spaces
        }

        /// A logical space's entry: its order key and its Spaces.
        public init(_ column: LogicalSpaces.Column) {
            self.init(orderKey: column.orderKey, spaces: Set(column.cells.map(\.space.managedID)))
        }
    }

    /// The order keys, first tile first. This is what is stored.
    public private(set) var keys: [String]

    /// An order from known keys, cleaned like a stored one.
    public init(keys: [String] = []) {
        self.keys = Self.validate(keys)
    }

    /// Builds from an untrusted stored value. Anything malformed is dropped.
    public init(stored: Any?) {
        keys = Self.validate((stored as? [Any])?.compactMap { $0 as? String } ?? [])
    }

    /// Keeps non-empty keys of a sane length, each once, up to `maxEntries`.
    private static func validate(_ raw: [String]) -> [String] {
        var seen = Set<String>()
        var result: [String] = []
        for key in raw where !key.isEmpty && key.count <= maxKeyLength && seen.insert(key).inserted {
            if result.count >= maxEntries { break }
            result.append(key)
        }
        return result
    }

    /// The place of a logical space in the order, if it has one.
    public func rank(of orderKey: String) -> Int? {
        keys.firstIndex(of: orderKey)
    }

    /// Brings the order up to date after the logical spaces were worked out
    /// again: a logical space whose order key changed (same Spaces, new key,
    /// old key gone: a rename, or a first desktop moved in Mission Control)
    /// keeps its place under the new key, and any other new one is added
    /// at the end. When the list is full, the oldest entries not in use make
    /// room; if none can go, nothing is added. Returns whether it changed.
    @discardableResult
    public mutating func update(previous: [Entry], current: [Entry]) -> Bool {
        let before = keys
        let live = Set(current.map(\.orderKey))
        for entry in current where rank(of: entry.orderKey) == nil {
            if let old = previous.first(where: { $0.spaces == entry.spaces && !live.contains($0.orderKey) }),
               let index = rank(of: old.orderKey) {
                keys[index] = entry.orderKey
            }
        }
        for entry in current where rank(of: entry.orderKey) == nil && entry.orderKey.count <= Self.maxKeyLength
            && !entry.orderKey.isEmpty {
            if keys.count >= Self.maxEntries {
                guard let unused = keys.firstIndex(where: { !live.contains($0) }) else { break }
                keys.remove(at: unused)
            }
            keys.append(entry.orderKey)
        }
        return keys != before
    }

    /// Swaps two logical spaces' places. Returns false (and changes nothing)
    /// unless both are in the order and differ.
    @discardableResult
    public mutating func swap(_ first: String, _ second: String) -> Bool {
        guard first != second, let a = rank(of: first), let b = rank(of: second) else { return false }
        keys.swapAt(a, b)
        return true
    }
}
