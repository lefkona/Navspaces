import AppKit
import NavspacesCore

/// The app's own preferences. Everything read back is validated.
@MainActor
final class Preferences {
    private let defaults = UserDefaults.standard

    /// The preference keys. Their names never change, so settings survive updates.
    private enum Key {
        static let spaceNames = "spaceNames"
        static let displayNames = "displayNames"
        /// Logical space key → what its tile shows instead of the number.
        static let tileLabels = "tileLabels"
        static let fallbackBar = "fallbackBar"
        static let showAppsOnHover = "showAppsOnHover"
        static let dragWindows = "dragWindows"
        static let displayMemory = "displayMemory"
        static let firstSpaceBuiltIn = "firstSpaceBuiltIn"
        static let firstSpaceExternal = "firstSpaceExternal"
        /// The logical spaces' order keys, first tile first.
        static let tileOrder = "tileOrder"
    }

    private(set) var names: Names

    /// Reads and validates the stored names and remembered displays.
    init() {
        names = Names(storedSpaces: defaults.object(forKey: Key.spaceNames),
                      storedDisplays: defaults.object(forKey: Key.displayNames),
                      storedLabels: defaults.object(forKey: Key.tileLabels))
        memory = DisplayMemory(stored: defaults.object(forKey: Key.displayMemory), boot: SystemBoot.current)
        tileOrder = TileOrder(stored: defaults.object(forKey: Key.tileOrder))
    }

    /// Changes the names and saves them.
    func updateNames(_ change: (inout Names) -> Void) {
        change(&names)
        defaults.set(names.spaces, forKey: Key.spaceNames)
        defaults.set(names.displays, forKey: Key.displayNames)
        defaults.set(names.labels, forKey: Key.tileLabels)
    }

    /// Which Spaces belong to which display, including unplugged displays.
    private(set) var memory: DisplayMemory

    /// Changes the remembered displays; saves only when `change` reports a change.
    func updateMemory(_ change: (inout DisplayMemory) -> Bool) {
        if change(&memory) { defaults.set(memory.stored, forKey: Key.displayMemory) }
    }

    /// The order of the logical spaces' tiles, chosen by the user.
    private(set) var tileOrder: TileOrder

    /// Changes the tile order; saves only when `change` reports a change.
    func updateTileOrder(_ change: (inout TileOrder) -> Bool) {
        if change(&tileOrder) { defaults.set(tileOrder.keys, forKey: Key.tileOrder) }
    }

    /// Whether first Spaces are shown: built-in display yes, external displays
    /// no, unless changed with `defaults write` (nothing in the app writes these).
    /// Read each time, so a change applies on the next refresh.
    var firstSpaceRule: FirstSpaceRule {
        FirstSpaceRule(storedBuiltIn: defaults.object(forKey: Key.firstSpaceBuiltIn),
                       storedExternal: defaults.object(forKey: Key.firstSpaceExternal))
    }

    /// "Floating bar when the menu bar item is hidden"; on unless the user turns it off.
    var fallbackBar: Bool {
        get { defaults.object(forKey: Key.fallbackBar) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Key.fallbackBar) }
    }

    /// "Show apps on hover"; on unless the user turns it off.
    var showAppsOnHover: Bool {
        get { defaults.object(forKey: Key.showAppsOnHover) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Key.showAppsOnHover) }
    }

    /// "Option-Control-drag windows to Spaces"; off until the user turns it on.
    /// (The key keeps its old name so the choice survives.)
    var dragWindows: Bool {
        get { defaults.object(forKey: Key.dragWindows) as? Bool ?? false }
        set { defaults.set(newValue, forKey: Key.dragWindows) }
    }
}

/// Keeps the Space list fresh: on every Space change, display change and wake,
/// plus every 60 seconds as a safety net.
@MainActor
final class SpaceMonitor {
    /// How often the Space list is re-read as a safety net.
    static let fallbackInterval: TimeInterval = 60
    /// How late that safety-net read may run.
    static let fallbackTolerance: TimeInterval = 5
    /// Bursts of notifications are coalesced into one read.
    static let coalesceDelay: TimeInterval = 0.1

    private(set) var snapshot = Snapshot.empty
    /// When the Space list was last read (monotonic clock).
    private(set) var lastRead: ContinuousClock.Instant?
    var onRefresh: ((Snapshot) -> Void)?

    private var timer: Timer?
    private var pending = false
    private var tokens: [(NotificationCenter, NSObjectProtocol)] = []

    /// Starts listening for changes and reads the Space list for the first time.
    func start() {
        let workspace = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.activeSpaceDidChangeNotification, NSWorkspace.didWakeNotification,
                     NSWorkspace.screensDidWakeNotification, NSWorkspace.didActivateApplicationNotification] {
            observe(workspace, name)
        }
        observe(NotificationCenter.default, NSApplication.didChangeScreenParametersNotification)

        timer = Timer.scheduledTimer(withTimeInterval: Self.fallbackInterval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { _ = self?.refresh() }
        }
        timer?.tolerance = Self.fallbackTolerance
        refresh()
    }

    /// Schedules a refresh whenever `name` is posted.
    private func observe(_ center: NotificationCenter, _ name: Notification.Name) {
        let token = center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.scheduleRefresh() }
        }
        tokens.append((center, token))
    }

    /// Reads the Space list after `coalesceDelay`, once for a burst of notifications.
    func scheduleRefresh() {
        guard !pending else { return }
        pending = true
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.coalesceDelay) { [weak self] in
            MainActor.assumeIsolated {
                self?.pending = false
                self?.refresh()
            }
        }
    }

    /// Reads now and tells the UI. Returns the new snapshot.
    @discardableResult
    func refresh() -> Snapshot {
        snapshot = SpaceReader.read()
        lastRead = .now
        onRefresh?(snapshot)
        return snapshot
    }

    /// Reads without notifying the UI (used while verifying a switch).
    func peek() -> Snapshot {
        SpaceReader.read()
    }
}

/// Switches Space by pressing the user's own Mission Control shortcuts,
/// then checks that it actually happened.
@MainActor
final class SpaceSwitcher {
    /// How a switch ended.
    enum Outcome: Equatable {
        case switched
        case alreadyThere
        case ignoredBusy
        case failed(String)
    }

    /// How long to wait for macOS to show the new Space before calling it failed.
    static let verifyTimeout: Duration = .seconds(1)
    /// How often the Space list is re-read while waiting.
    static let pollInterval: Duration = .milliseconds(50)
    /// Pause before pressing a Switch to Desktop shortcut a second time.
    static let retryDelay: Duration = .milliseconds(300)

    private let monitor: SpaceMonitor
    private(set) var busy = false

    /// Verifies switches by reading the Space list through `monitor`.
    init(monitor: SpaceMonitor) {
        self.monitor = monitor
    }

    /// Switches to one Space. Ignored (`ignoredBusy`) while another switch is
    /// running. `allowSteps` false (Option-Control drag) never steps.
    func switchTo(spaceID: UInt64, allowSteps: Bool = true) async -> Outcome {
        guard !busy else { return .ignoredBusy }
        busy = true
        defer {
            busy = false
            monitor.refresh()
        }
        return await perform(spaceID, allowSteps: allowSteps)
    }

    /// Switches several displays (a logical space) one after another, each
    /// confirmed before the next; a failure on one display doesn't stop the
    /// others. Then, if `focusOn` is showing but doesn't have the focus (pressing
    /// another display's shortcut can move it), presses its own shortcut once
    /// more, so the focus stays on the display the user clicked on.
    /// Returns nil, pressing nothing, while another switch is running.
    func switchAll(_ spaceIDs: [UInt64], focusOn: UInt64?) async -> [(spaceID: UInt64, outcome: Outcome)]? {
        guard !busy else { return nil }
        busy = true
        defer {
            busy = false
            monitor.refresh()
        }
        var results: [(spaceID: UInt64, outcome: Outcome)] = []
        for spaceID in spaceIDs {
            let outcome = await perform(spaceID)
            results.append((spaceID, outcome))
            // Without Accessibility nothing can be pressed; say so once.
            if outcome == .failed(SwitchPlanner.permissionMessage) { return results }
        }
        if let focusOn { await refocus(on: focusOn) }
        return results
    }

    /// Presses `spaceID`'s own shortcut if it's showing without the focus. Quiet:
    /// if it doesn't take, the switch itself still worked.
    private func refocus(on spaceID: UInt64) async {
        guard KeyPoster.hasPermission,
              case let .pressHotkey(id, combo, _)? = SwitchPlanner.refocusPlan(on: spaceID, in: monitor.peek(),
                                                                                hotkeys: HotkeyReader.read()),
              await KeyPoster.press(combo, hotkeyID: id) else { return }
        if !(await waitUntil { $0.activeSpaceID == spaceID }) {
            log.notice("Focus did not come back to the clicked display")
        }
    }

    /// Plans, presses and confirms one switch; `allowSteps` false never steps
    /// (Option-Control drag presses only Switch to Desktop shortcuts).
    private func perform(_ spaceID: UInt64, allowSteps: Bool = true) async -> Outcome {
        let snapshot = monitor.peek()
        let plan = SwitchPlanner.plan(to: spaceID, in: snapshot, hotkeys: HotkeyReader.read(),
                                      pointerDisplay: Screens.pointerIdentifier(), allowSteps: allowSteps)
        switch plan {
        case .alreadyThere:
            return .alreadyThere
        case .unavailable(let problem):
            return .failed(SwitchPlanner.message(for: problem))
        case let .pressHotkey(id, combo, desktop):
            if let missing = permissionMissing() { return missing }
            return await press(id, combo, desktop: desktop, reaching: spaceID)
        case let .step(id, combo, count):
            if let missing = permissionMissing() { return missing }
            return await step(id, combo, count: count, reaching: spaceID)
        }
    }

    /// nil when the app may press keys; otherwise asks for Accessibility and says how to allow it.
    private func permissionMissing() -> Outcome? {
        guard !KeyPoster.hasPermission else { return nil }
        KeyPoster.requestPermission()
        return .failed(SwitchPlanner.permissionMessage)
    }

    /// Presses "Switch to Desktop N", once more if the first press didn't take.
    private func press(_ id: Int, _ combo: KeyCombo, desktop: Int, reaching spaceID: UInt64) async -> Outcome {
        for attempt in 0..<2 {
            if attempt > 0 { try? await Task.sleep(for: Self.retryDelay) }
            guard await KeyPoster.press(combo, hotkeyID: id) else { break }
            if await waitUntil({ self.isCurrent(spaceID, in: $0) }) { return .switched }
        }
        log.notice("Switch by desktop shortcut did not take effect")
        return .failed(SwitchPlanner.desktopShortcutFailedMessage(desktop: desktop))
    }

    /// Presses "Move left/right a space" `count` times, stopping when a press doesn't move.
    private func step(_ id: Int, _ combo: KeyCombo, count: Int, reaching spaceID: UInt64) async -> Outcome {
        for _ in 0..<count {
            let before = currentSpace(on: spaceID, in: monitor.peek())
            guard await KeyPoster.press(combo, hotkeyID: id) else { break }
            let moved = await waitUntil { self.currentSpace(on: spaceID, in: $0) != before }
            if !moved { break }
        }
        if isCurrent(spaceID, in: monitor.peek()) { return .switched }
        log.notice("Switch by stepping did not reach the target")
        return .failed(SwitchPlanner.stepFailedMessage)
    }

    /// True when the Space's display shows it.
    private func isCurrent(_ spaceID: UInt64, in snapshot: Snapshot) -> Bool {
        snapshot.locate(spaceID: spaceID).map { $0.display.currentSpaceID == spaceID } ?? false
    }

    /// The current Space of the display that owns `spaceID`.
    private func currentSpace(on spaceID: UInt64, in snapshot: Snapshot) -> UInt64? {
        snapshot.locate(spaceID: spaceID)?.display.currentSpaceID
    }

    /// Re-reads the Space list until `condition` holds or `verifyTimeout` has
    /// passed. Measured on the monotonic clock, so a change of the Mac's time
    /// (time zone, network time) can't cut the wait short or stretch it.
    private func waitUntil(_ condition: (Snapshot) -> Bool) async -> Bool {
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: Self.verifyTimeout)
        while clock.now < deadline {
            try? await Task.sleep(for: Self.pollInterval)
            if condition(monitor.peek()) { return true }
        }
        return false
    }
}
