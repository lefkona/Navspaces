import Foundation

/// Remembers which Spaces belonged to which display, so a display that is
/// unplugged keeps its Spaces grouped under its name (a "disconnected" display).
///
/// macOS itself moves an unplugged display's Spaces onto a connected display;
/// the app can't stop that. It only remembers the grouping and shows it: in the
/// bar (as a separate group) and in the "Manage displays and spaces" window.
/// Stored in the app's own preferences; everything read back is validated.
public struct DisplayMemory: Equatable, Sendable {
    /// A Space as last seen on its own display.
    public struct RememberedSpace: Equatable, Sendable {
        /// The Space's name key when it was last seen on its display.
        public let key: String
        /// macOS's id for the Space; valid until the Mac restarts (macOS reuses
        /// ids after a restart), so nil when it was saved in an earlier boot.
        public let managedID: UInt64?
        /// The name the bar showed for it.
        public let name: String

        public init(key: String, managedID: UInt64?, name: String) {
            self.key = key
            self.managedID = managedID
            self.name = name
        }

        /// True when `space` is this remembered Space. The id is used within the
        /// boot it was saved in; the key only when it's built from the Space's
        /// own UUID (a display's first desktop has none, so its key depends on
        /// the display).
        public func matches(_ space: Space) -> Bool {
            managedID == space.managedID || (!space.uuid.isEmpty && space.nameKey == key)
        }
    }

    /// Everything remembered about one display.
    public struct Record: Equatable, Sendable {
        /// Display identifier (UUID).
        public let identifier: String
        /// The display's name when it was last connected.
        public var name: String
        public var spaces: [RememberedSpace]
        /// When it was last connected, seconds since 1970.
        public var lastSeen: Double
        /// The Mac's built-in display (decides whether its first Space is shown).
        public var builtIn: Bool
        /// The boot (`kern.bootsessionuuid`) its Spaces' ids were seen in; nil
        /// when unknown, and then no id is trusted.
        public var boot: String?

        public init(identifier: String, name: String, spaces: [RememberedSpace], lastSeen: Double, builtIn: Bool = false,
                    boot: String? = nil) {
            self.identifier = identifier
            self.name = name
            self.spaces = spaces
            self.lastSeen = lastSeen
            self.builtIn = builtIn
            self.boot = boot
        }

        public var nameKey: String { "display:" + identifier }
    }

    /// At most this many displays are remembered (the most recently seen ones).
    public static let maxDisplays = 16
    /// At most this many Spaces per display.
    public static let maxSpaces = 64
    /// Longer stored strings are dropped.
    static let maxText = 256
    /// At most this many stored entries are looked at, so a huge or hostile
    /// preferences file can't make loading slow.
    static let maxStoredEntries = 1024
    /// lastSeen of a connected display is refreshed at most this often, so
    /// preferences aren't rewritten on every refresh.
    static let touchInterval: Double = 3600

    /// Display identifier → what's remembered about it. Look one up with
    /// `record(for:)`, which ignores case.
    public private(set) var records: [String: Record] = [:]

    /// The record of a display, its identifier compared ignoring case.
    public func record(for identifier: String) -> Record? {
        key(for: identifier).flatMap { records[$0] }
    }

    /// The key `records` holds a display under, compared ignoring case.
    private func key(for identifier: String) -> String? {
        records.keys.first { Display.same($0, identifier) }
    }

    /// Whether a display is connected in `snapshot`, compared ignoring case.
    private static func isConnected(_ identifier: String, in snapshot: Snapshot) -> Bool {
        snapshot.displays.contains { Display.same($0.identifier, identifier) }
    }

    public init() {}

    /// Builds from the untrusted stored form (`stored`); anything malformed is
    /// skipped. Space ids saved in another boot than `boot` (the Mac's current
    /// one) are dropped: macOS reuses them after a restart.
    public init(stored raw: Any?, boot: String? = nil) {
        guard let dict = raw as? [String: Any] else { return }
        // The most recently seen displays first, so the cap keeps those (as `update` does).
        // Only the first `maxStoredEntries` are looked at; more come only from a damaged file.
        let candidates = dict.prefix(Self.maxStoredEntries).compactMap { id, value -> (String, [String: Any], Double)? in
            guard let entry = value as? [String: Any],
                  let lastSeen = (entry["lastSeen"] as? NSNumber)?.doubleValue, lastSeen.isFinite else { return nil }
            return (id, entry, lastSeen)
        }.sorted { ($0.2, $0.0) > ($1.2, $1.0) }
        for (id, entry, lastSeen) in candidates {
            if records.count >= Self.maxDisplays { break }
            guard !id.isEmpty, id.count <= Self.maxText, id != Display.combinedIdentifier, key(for: id) == nil,
                  let name = entry["name"] as? String, name.count <= Self.maxText,
                  let list = entry["spaces"] as? [Any] else { continue }
            let storedBoot = (entry["boot"] as? String).flatMap { $0.count <= Self.maxText ? $0 : nil }
            let sameBoot = boot != nil && storedBoot == boot
            let spaces = list.prefix(Self.maxSpaces).compactMap { item -> RememberedSpace? in
                guard let s = item as? [String: Any],
                      let key = s["key"] as? String, !key.isEmpty, key.count <= Self.maxText,
                      let spaceName = s["name"] as? String, spaceName.count <= Self.maxText else { return nil }
                let spaceID = sameBoot ? (s["id"] as? NSNumber)?.uint64Value : nil
                return RememberedSpace(key: key, managedID: spaceID, name: NameSanitizer.sanitize(spaceName))
            }
            // Older records have no "builtIn"; they (and anything malformed) read as external.
            records[id] = Record(identifier: id, name: NameSanitizer.sanitize(name), spaces: spaces, lastSeen: lastSeen,
                                 builtIn: entry["builtIn"] as? Bool ?? false, boot: sameBoot ? boot : nil)
        }
    }

    /// The form saved to preferences.
    public var stored: [String: Any] {
        records.mapValues { record in
            var entry: [String: Any] = [
                "name": record.name,
                "lastSeen": record.lastSeen,
                "builtIn": record.builtIn,
                "spaces": record.spaces.map { space in
                    var item: [String: Any] = ["key": space.key, "name": space.name]
                    if let id = space.managedID { item["id"] = NSNumber(value: id) }
                    return item
                },
            ]
            if let boot = record.boot { entry["boot"] = boot }
            return entry
        }
    }

    /// Remembered displays that aren't connected in `snapshot`, most recently seen first.
    public func disconnected(in snapshot: Snapshot) -> [Record] {
        records.values.filter { !Self.isConnected($0.identifier, in: snapshot) }
            .sorted { ($0.lastSeen, $0.identifier) > ($1.lastSeen, $1.identifier) }
    }

    /// The disconnected display a live Space belongs to, if any.
    public func ghostOwner(of space: Space, in snapshot: Snapshot) -> Record? {
        disconnected(in: snapshot).first { $0.spaces.contains { $0.matches(space) } }
    }

    /// Records what each connected display holds now. Spaces that belong to a
    /// disconnected display stay with it instead of joining the display macOS
    /// moved them to. Does nothing when macOS reports one shared Space list.
    /// `boot` (the Mac's current boot, nil when unknown) is saved with the ids.
    /// - Returns: true when something changed and should be saved.
    @discardableResult
    public mutating func update(with snapshot: Snapshot, displayName: (Display) -> String,
                                spaceName: (Space) -> String, isBuiltIn: (Display) -> Bool = { _ in false },
                                now: Double, boot: String? = nil) -> Bool {
        guard !snapshot.isEmpty, !snapshot.displays.contains(where: \.spansAllDisplays) else { return false }
        let ghosts = disconnected(in: snapshot)
        var changed = false
        for display in snapshot.displays where !display.spaces.isEmpty {
            let own = display.spaces.filter { space in !ghosts.contains { $0.spaces.contains { $0.matches(space) } } }
            let spaces = own.prefix(Self.maxSpaces).map {
                RememberedSpace(key: $0.nameKey, managedID: $0.managedID, name: NameSanitizer.sanitize(spaceName($0)))
            }
            let name = NameSanitizer.sanitize(displayName(display))
            let key = key(for: display.identifier) ?? display.identifier
            var record = records[key] ?? Record(identifier: display.identifier, name: name, spaces: [], lastSeen: 0)
            let stale = now - record.lastSeen >= Self.touchInterval
            let builtIn = isBuiltIn(display)
            if record.name != name || record.spaces != spaces || record.builtIn != builtIn || record.boot != boot
                || stale {
                record.name = name
                record.spaces = spaces
                record.builtIn = builtIn
                record.boot = boot
                record.lastSeen = now
                records[key] = record
                changed = true
            }
        }
        // Keep the most recently seen displays.
        if records.count > Self.maxDisplays {
            let keep = records.values.sorted { $0.lastSeen > $1.lastSeen }.prefix(Self.maxDisplays).map(\.identifier)
            records = records.filter { keep.contains($0.key) }
            changed = true
        }
        return changed
    }

    /// Takes one Space out of a disconnected display's group. From then on the
    /// app treats it as belonging to the display macOS moved it to.
    /// Returns false if the display is connected or unknown, or the Space isn't in its group.
    @discardableResult
    public mutating func removeSpace(_ space: RememberedSpace, from identifier: String, snapshot: Snapshot) -> Bool {
        guard let key = key(for: identifier), var record = records[key], !Self.isConnected(identifier, in: snapshot),
              let index = record.spaces.firstIndex(of: space) else { return false }
        record.spaces.remove(at: index)
        records[key] = record
        return true
    }

    /// Puts a Space back into a disconnected display's group at `index`
    /// (undoing `removeSpace`). Returns false if the display is connected or
    /// unknown, or the Space is already there.
    @discardableResult
    public mutating func insertSpace(_ space: RememberedSpace, at index: Int, into identifier: String,
                                     snapshot: Snapshot) -> Bool {
        guard let key = key(for: identifier), var record = records[key], !Self.isConnected(identifier, in: snapshot),
              !record.spaces.contains(space), record.spaces.count < Self.maxSpaces else { return false }
        record.spaces.insert(space, at: min(max(index, 0), record.spaces.count))
        records[key] = record
        return true
    }

    /// Brings back a forgotten display's record (undoing `forget`). Returns
    /// false if the display is connected or already remembered, or memory is full.
    @discardableResult
    public mutating func restore(_ record: Record, snapshot: Snapshot) -> Bool {
        guard key(for: record.identifier) == nil, records.count < Self.maxDisplays,
              !Self.isConnected(record.identifier, in: snapshot) else { return false }
        records[record.identifier] = record
        return true
    }

    /// Forgets a display that isn't connected. Returns false if it's connected or unknown.
    @discardableResult
    public mutating func forget(_ identifier: String, snapshot: Snapshot) -> Bool {
        guard let key = key(for: identifier), !Self.isConnected(identifier, in: snapshot) else { return false }
        records[key] = nil
        return true
    }
}
