# Tile Order Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Let the user swap two logical spaces in Manage displays and spaces by dragging one heading onto another. The tile order is stored in the app's own preferences and is not affected by Mission Control.

**Architecture:** A new pure type `TileOrder` in `NavspacesCore` holds the stored order (validated, capped). It appends new logical spaces, carries a renamed space's place to its new key, and swaps two entries. `LogicalSpaces` gives each column an `orderKey` and sorts columns by the order before numbering them. `BarController` updates and saves the order on every rebuild and offers `swapTiles`. `ManageWindowController` turns a heading press-and-drag into a swap, with undo.

**Tech Stack:** Swift 6 toolchain (Swift 5 mode), AppKit, Foundation, XCTest. Apple frameworks only.

**Spec:** `docs/superpowers/specs/2026-12-09-tile-order-design.md`

## Global Constraints

- No third-party dependencies, no new system or private API, no entitlements. The feature only reads and writes the app's own preferences (`io.github.lefkona.Navspaces`).
- New preference key: `tileOrder`, an array of strings. At most 256 entries (`TileOrder.maxEntries`), each 1…200 characters (`TileOrder.maxKeyLength`). Anything malformed is ignored, never trapped on.
- Order key of a column: its `Column.key` when the logical space has a name the user gave it. When it shows the default "Desktop N", the key is its first cell's `space.nameKey` instead (already `"space:<uuid>"`).
- Mission Control order must never change the stored order or the tile order.
- Every type, function and non-obvious property gets a `///` comment. No force-unwraps of stored or macOS data. Compare display identifiers ignoring case.
- `UserManual.swift` and `docs/08-user-manual.md` must stay identical (`UserManualTests`).
- New file → add it to the code map in `docs/02-architecture.md` §2.6.
- Work on branch `tile-order`, created from `dev`. The PR targets `dev`.

## Review Focus

1. **A corrupt or hostile `tileOrder` preference** (a string, mixed types, duplicates, 10,000 items, very long strings): the app starts, keeps the well-formed unique entries up to the cap, and never crashes. → Task 1 test `testStoredValueIsValidated`.
2. **An unnamed Space moved in Mission Control** (its desktop number changes, its uuid doesn't): its tile stays where it was. → Task 2 test `testUnnamedSpaceKeepsPlaceWhenMissionControlReorders`.
3. **Renaming a logical space into an existing name** (Tech → Home): Home keeps its own place, nothing else moves, and the stale "tech" entry stays harmlessly. → Task 1 test `testRenameIntoExistingNameDoesNotCarry`.
4. **Undo of a heading rename**: the place carries back to the old key. → Task 1 test `testRenameCarriesPlaceBothWays`.
5. **A drop on the same heading, outside the headings, or for a key not in the list**: nothing changes, and a quick click on a heading still switches every display. → Task 1 test `testSwapNeedsTwoKnownDifferentKeys`, plus the manual checks in Task 4.

---

### Task 1: `TileOrder` (stored order, pure logic)

**Files:**
- Create: `Sources/NavspacesCore/TileOrder.swift`
- Test: `Tests/NavspacesCoreTests/TileOrderTests.swift`

**Interfaces:**
- Produces:
  - `public struct TileOrder: Equatable, Sendable`
  - `public static let maxEntries = 256`, `public static let maxKeyLength = 200`
  - `public private(set) var keys: [String]`, the stored order (also what gets saved)
  - `public init(keys: [String] = [])`, cleaned the same way as `init(stored:)`
  - `public init(stored: Any?)`: keeps only `String` items that are non-empty and ≤ `maxKeyLength`, drops later duplicates, stops at `maxEntries`
  - `public func rank(of orderKey: String) -> Int?`
  - `public struct Entry: Equatable, Sendable { public let orderKey: String; public let spaces: Set<String> }`, with a public memberwise `init(orderKey:spaces:)`. `spaces` holds the cells' `space.nameKey`s. Task 2 adds `init(_ column: LogicalSpaces.Column)`.
  - `@discardableResult public mutating func update(previous: [Entry], current: [Entry]) -> Bool`
  - `@discardableResult public mutating func swap(_ first: String, _ second: String) -> Bool`

- [ ] **Step 0: Create the branch**

```bash
git switch dev && git pull && git switch -c tile-order
```

- [ ] **Step 1: Write the failing tests** in `TileOrderTests.swift`

```swift
func testStoredValueIsValidated() {
    XCTAssertEqual(TileOrder(stored: "garbage").keys, [])
    XCTAssertEqual(TileOrder(stored: ["home", 7, "", "home", "tech"]).keys, ["home", "tech"])
    XCTAssertEqual(TileOrder(stored: [String(repeating: "x", count: 201), "a"]).keys, ["a"])
    XCTAssertEqual(TileOrder(stored: (0..<10_000).map { "k\($0)" }).keys.count, TileOrder.maxEntries)
}

func testFirstUpdateRecordsNaturalOrder() {
    var order = TileOrder()
    XCTAssertTrue(order.update(previous: [], current: [e("home", 1, 4), e("music", 2, 5), e("tech", 3, 6)]))
    XCTAssertEqual(order.keys, ["home", "music", "tech"])
    XCTAssertFalse(order.update(previous: [], current: [e("home", 1, 4)]))  // nothing new
}

func testNewLogicalSpaceGoesToTheEnd() {
    var order = TileOrder(keys: ["tech", "home"])
    order.update(previous: [], current: [e("home", 1), e("tech", 2), e("work", 3)])
    XCTAssertEqual(order.keys, ["tech", "home", "work"])
}

func testRenameCarriesPlaceBothWays() {
    var order = TileOrder(keys: ["home", "space:U-2", "tech"])
    // Naming the unnamed Space "Music": same Spaces, new key, old key gone.
    XCTAssertTrue(order.update(previous: [e("home", 1), e("space:U-2", 2), e("tech", 3)],
                               current: [e("home", 1), e("music", 2), e("tech", 3)]))
    XCTAssertEqual(order.keys, ["home", "music", "tech"])
    // Undo brings the old key back in the same place.
    order.update(previous: [e("home", 1), e("music", 2), e("tech", 3)],
                 current: [e("home", 1), e("space:U-2", 2), e("tech", 3)])
    XCTAssertEqual(order.keys, ["home", "space:U-2", "tech"])
}

func testRenameIntoExistingNameDoesNotCarry() {
    var order = TileOrder(keys: ["home", "music", "tech"])
    XCTAssertFalse(order.update(previous: [e("home", 1), e("music", 2), e("tech", 3)],
                                current: [e("home", 1, 3), e("music", 2)]))
    XCTAssertEqual(order.keys, ["home", "music", "tech"])
}

func testSplitColumnStartsAtTheEnd() {
    var order = TileOrder(keys: ["home", "tech"])
    // One Space of the two-display Home column renamed "Work".
    order.update(previous: [e("home", 1, 4), e("tech", 2)], current: [e("home", 1), e("tech", 2), e("work", 4)])
    XCTAssertEqual(order.keys, ["home", "tech", "work"])
}

func testSwapNeedsTwoKnownDifferentKeys() {
    var order = TileOrder(keys: ["home", "music", "tech"])
    XCTAssertTrue(order.swap("tech", "music"))
    XCTAssertEqual(order.keys, ["home", "tech", "music"])
    XCTAssertFalse(order.swap("tech", "tech"))
    XCTAssertFalse(order.swap("tech", "work"))
    XCTAssertEqual(order.keys, ["home", "tech", "music"])
}

func testFullListDropsEntriesNotInUseFirst() {
    var order = TileOrder(keys: (0..<TileOrder.maxEntries).map { "old\($0)" })
    order.update(previous: [], current: [e("old5", 1), e("new", 2)])
    XCTAssertEqual(order.keys.count, TileOrder.maxEntries)
    XCTAssertEqual(order.keys.last, "new")
    XCTAssertNotNil(order.rank(of: "old5"))
    XCTAssertNil(order.rank(of: "old0"))  // the oldest unused entry went first
}

/// An entry with Spaces "S-<n>".
private func e(_ key: String, _ spaces: Int...) -> TileOrder.Entry {
    TileOrder.Entry(orderKey: key, spaces: Set(spaces.map { "S-\($0)" }))
}
```

- [ ] **Step 2: Run them and see them fail**

Run: `swift test --filter TileOrderTests`
Expected: compile error, `cannot find 'TileOrder' in scope`.

- [ ] **Step 3: Implement `TileOrder` in `Sources/NavspacesCore/TileOrder.swift`**

`update` works in this order:

```
1. live = set of current orderKeys
2. for each current entry whose orderKey has no rank:
     if a previous entry has the same `spaces`, its orderKey has a rank,
     and that key is not in `live`: replace that key in place (rename carry)
3. for each current entry still without a rank, in `current` order:
     if keys.count == maxEntries: remove the first (oldest) key not in `live`;
       if there is none, stop adding
     append its orderKey
4. return whether `keys` changed
```

Write a type comment that explains why an order is stored: Mission Control order must not move tiles, and renaming keeps the place.

- [ ] **Step 4: Run the tests and see them pass**

Run: `swift test --filter TileOrderTests`
Expected: all 8 tests pass.

- [ ] **Step 5: Commit**

```bash
git add Sources/NavspacesCore/TileOrder.swift Tests/NavspacesCoreTests/TileOrderTests.swift
git commit -m "Add TileOrder: the stored order of logical spaces"
```

---

### Task 2: `LogicalSpaces` sorts by the stored order

**Files:**
- Modify: `Sources/NavspacesCore/LogicalSpaces.swift` (the `Column` struct, the `init`, and the type comment that says "Nothing is stored")
- Modify: `Sources/NavspacesCore/TileOrder.swift` (add `Entry.init(_ column:)`)
- Test: `Tests/NavspacesCoreTests/LogicalSpacesTests.swift`

**Interfaces:**
- Consumes: `TileOrder.rank(of:)`, `TileOrder.Entry` (Task 1).
- Produces:
  - `Column.orderKey: String`: `key` when `title` differs from `Names.defaultName(for: cells[0].space)`, otherwise `cells[0].space.nameKey`
  - `LogicalSpaces.init(snapshot:memory:names:order:screenOrder:showsFirstSpace:)` with `order: TileOrder = TileOrder()`, so existing call sites still compile
  - `TileOrder.Entry.init(_ column: LogicalSpaces.Column)`: `orderKey = column.orderKey`, `spaces = Set(column.cells.map(\.space.nameKey))`

- [ ] **Step 1: Write the failing tests** in `LogicalSpacesTests.swift` (the `logical` helper gets an `order: TileOrder = TileOrder()` parameter)

```swift
func testStoredOrderSortsColumnsAndNumbers() {
    let (snapshot, names) = homeMusicTech
    let result = logical(snapshot, names, order: TileOrder(keys: ["home", "tech", "music"]))
    XCTAssertEqual(result.columns.map(\.title), ["Home", "Tech", "Music"])
    XCTAssertEqual(result.columns.map(\.number), [1, 2, 3])
    XCTAssertEqual(result.columns[1].cells.map(\.space.managedID), [3, 6])  // Spaces go with their column
}

func testColumnsMissingFromOrderFollowInNaturalOrder() {
    let (snapshot, names) = homeMusicTech
    XCTAssertEqual(logical(snapshot, names, order: TileOrder(keys: ["tech", "gone"])).columns.map(\.title),
                   ["Tech", "Home", "Music"])
}

func testOrderKeyIsNameOrSpaceKey() {
    let (snapshot, names) = make([("AAAA-1111", 1, [(1, "Home"), (2, nil)])])
    XCTAssertEqual(logical(snapshot, names).columns.map(\.orderKey), ["home", "space:U-2"])
}

func testUnnamedSpaceKeepsPlaceWhenMissionControlReorders() {
    // Space 2 (unnamed) was second; Mission Control moved it first, so it is now "Desktop 1".
    let (before, names) = make([("AAAA-1111", 1, [(1, "Home"), (2, nil), (3, "Tech")])])
    let order = TileOrder(keys: logical(before, names).columns.map(\.orderKey))
    let (after, _) = make([("AAAA-1111", 1, [(2, nil), (1, "Home"), (3, "Tech")])])
    XCTAssertEqual(logical(after, names, order: order).columns.map { $0.cells[0].space.managedID }, [1, 2, 3])
}
```

(In the last test the same uuids give the same name keys, so `names` from `before` still applies.)

- [ ] **Step 2: Run them and see them fail**

Run: `swift test --filter LogicalSpacesTests`
Expected: compile errors (no `order:` parameter, no `orderKey`).

- [ ] **Step 3: Implement.** In the `init`, build the drafts as today. Then stable-sort them by `(order.rank(of: orderKey) ?? Int.max, natural index)` before the `columns = …enumerated()` numbering step. Store `orderKey` on `Column`. Update the type comment: the grouping is still worked out from names, and only the order is stored. Add `Entry.init(_ column:)`.

- [ ] **Step 4: Run all core tests**

Run: `swift test`
Expected: all tests pass, the old `LogicalSpacesTests` and `SwitchPlannerTests` included.

- [ ] **Step 5: Commit**

```bash
git add Sources/NavspacesCore Tests/NavspacesCoreTests/LogicalSpacesTests.swift
git commit -m "Sort logical spaces by the stored tile order"
```

---

### Task 3: Store the order and keep it up to date

**Files:**
- Modify: `Sources/Navspaces/Core.swift` (`Preferences`)
- Modify: `Sources/Navspaces/BarController.swift` (`rebuild()`, new `swapTiles`)

**Interfaces:**
- Consumes: `TileOrder(stored:)`, `.keys`, `.update(previous:current:)`, `.swap`, `TileOrder.Entry.init(_ column:)`, the `LogicalSpaces.init(… order:)` from Tasks 1–2.
- Produces:
  - `Preferences.Key.tileOrder = "tileOrder"`, `Preferences.tileOrder: TileOrder` (`private(set)`, read in `init` with `TileOrder(stored:)`)
  - `func updateTileOrder(_ change: (inout TileOrder) -> Bool)`: saves `tileOrder.keys` only when `change` returns true, like `updateMemory`
  - `BarController.swapTiles(_ first: String, _ second: String) -> Bool`: takes order keys, swaps, saves and redraws when they swapped, and returns whether they did

- [ ] **Step 1: Implement the `Preferences` part** as above.

- [ ] **Step 2: Implement the `rebuild()` part.** Before replacing `logical`, take `let previous = logical.columns.map(TileOrder.Entry.init)`. Build `logical` with `order: prefs.tileOrder`. Then run `prefs.updateTileOrder { $0.update(previous: previous, current: logical.columns.map(TileOrder.Entry.init)) }`. If the order changed, build `logical` once more with the new order, so a renamed column shows in its carried place in this same redraw.

- [ ] **Step 3: Implement `swapTiles`.**

- [ ] **Step 4: Build and run the tests**

Run: `swift build && swift test`
Expected: build succeeds; all tests pass.

- [ ] **Step 5: Check by hand.** Run `scripts/bundle.sh 0.1.0`, then remove and re-add Navspaces under Privacy & Security, because a rebuilt app needs its permissions granted again. Launch it. `defaults read io.github.lefkona.Navspaces tileOrder` lists the current tiles in menu bar order. Move a Space in Mission Control: the tiles don't move. Rename a heading in Manage: it keeps its place. Command-Z: it keeps its place again.

- [ ] **Step 6: Commit**

```bash
git add Sources/Navspaces/Core.swift Sources/Navspaces/BarController.swift
git commit -m "Store the tile order in preferences and keep it current"
```

---

### Task 4: Drag a heading onto another to swap them

**Files:**
- Modify: `Sources/Navspaces/BarViews.swift` (`TileView`)
- Modify: `Sources/Navspaces/ManageWindow.swift` (`headerRow`, `fill`, new `pressHeading` and `swapColumns`, the type comment, the hint)

**Interfaces:**
- Consumes: `BarController.swapTiles(_:_:) -> Bool` (Task 3), `Column.orderKey` (Task 2), the existing `track(_:from:hint:target:highlight:)`, `isQuick(_:)`, `switchTo(_:)`, `applyNames(_:action:)`.
- Produces:
  - `TileView.dropTarget: Bool`: redraws when set, and is drawn with the same 2.5 pt `labelColor` ring as `model.armed`
  - `ManageWindowController.headings: [(view: TileView, orderKey: String)]`: cleared in `fill`, filled in `headerRow`

- [ ] **Step 1: Add `TileView.dropTarget`** and draw it as `if model.armed || dropTarget { … }`.

- [ ] **Step 2: Add heading press handling.** In `headerRow`, keep `onClick` and `onRename`, which serve VoiceOver and the right-click menu. Add `tile.onPress` that calls `pressHeading(tile, key: column.key, orderKey: column.orderKey, event:)`:
  - Control-click or double-click: `applyNames(bar.askNames(for: .logical(key)), action: "Rename Logical Space")`.
  - Otherwise `track`, with this hint: `"Drop on another tile name to swap the two columns."`. The target is the heading under the window point whose `orderKey` differs from the dragged one. `highlight` sets `dropTarget` on exactly that heading.
  - `.click` with `isQuick(event)`: `switchTo(.logical(key))`. `.dropped(other?)`: `swapColumns(orderKey, other)`. `.dropped(nil)`: nothing.

- [ ] **Step 3: Add `swapColumns(_ first: String, _ second: String)`.** Use `guard bar.swapTiles(first, second)`, then `reload(force: true)`. Register undo that calls `swapColumns(first, second)` again. A swap is its own inverse, so running it from undo registers the redo. Set the action name to `"Swap Tiles"`.

- [ ] **Step 4: Update the copy.** In the general hint (`fill`), after "Double-click to rename. ", add: `"Drag a tile name onto another to swap the two columns. "`. In the type comment, add a bullet for the swap and add swaps to the Command-Z line.

- [ ] **Step 5: Build, bundle and check by hand**

Run: `swift build && scripts/bundle.sh 0.1.0 && scripts/security-check.sh build/Navspaces.app`
Expected: build and both scripts succeed.

Then remove and re-add Navspaces under Privacy & Security, launch it, and check in Manage displays and spaces with Home, Music, Tech:
1. Drag Tech onto Music: Music lights up while you hover it. After the drop the grid shows Home, Tech, Music with every display's Spaces in the right columns, and the menu bar tiles match (numbers 1, 2, 3).
2. Command-Z puts them back and Shift-Command-Z swaps them again.
3. A quick click on a heading still switches every display, and a double-click still renames.
4. Dropping on the same heading or on empty space changes nothing.
5. Holding a heading for 1 s without moving, then letting go, doesn't switch.

- [ ] **Step 6: Commit**

```bash
git add Sources/Navspaces/BarViews.swift Sources/Navspaces/ManageWindow.swift
git commit -m "Manage window: drag a heading onto another to swap the columns"
```

---

### Task 5: Disconnected displays' bars line up under the columns

**Files:**
- Modify: `Sources/Navspaces/ManageWindow.swift` (`barView`, its call in `fill`)
- Modify: `Sources/Navspaces/BarViews.swift` (`NotAssignedView`, if needed for a text-less cell)

**Interfaces:**
- Consumes: `LogicalSpaces.columns`, `Column.cell(on:)`, `DisplayOverview.Section.rows` (each `Row.spaceID`).
- Produces: `barView(_ section:, logical: LogicalSpaces, labelWidth:, tileWidth:)`

- [ ] **Step 1: Lay out the bar.** Draw the name label first, then one cell per `logical.columns`. Use `column.cell(on: section.identifier)` and match the row whose `spaceID == cell.space.managedID` to draw today's ghost tile, keeping its press, rename and switch handling. When a column has no cell or no matching row, draw an empty dashed `NotAssignedView` with no text and no tooltip. Don't register it in `placeholders`, so it isn't a drop target. Rows that weren't placed in a column (no `spaceID`, full-screen, or not found in any column) follow after `Metrics.groupPadding`, drawn as today. Keep "No Spaces" when `section.rows` is empty.

- [ ] **Step 2: Build, bundle and check by hand**

Run: `swift build && scripts/bundle.sh 0.1.0`
Expected: build succeeds.

With the two unplugged displays from the owner's screenshot, check the following:
1. The DELL bar shows 6 Home under Home, 5 Music under Music and 4 Tech under Tech.
2. After a heading swap, both bars follow the columns.
3. Dragging a disconnected Space onto the Built-in row still lights the row and moves it.
4. The Forget buttons line up after equal-width bars.

- [ ] **Step 3: Commit**

```bash
git add Sources/Navspaces/ManageWindow.swift Sources/Navspaces/BarViews.swift
git commit -m "Manage window: disconnected displays' Spaces line up under their columns"
```

---

### Task 6: Documentation

**Files:**
- Modify: `docs/08-user-manual.md` and `Sources/NavspacesCore/UserManual.swift` (identical text)
- Modify: `docs/01-requirements.md` (line 85 numbering rule; line 65 Manage window undo list)
- Modify: `docs/03-ui-ux.md` (line 17 numbering; line 75–81 Manage window)
- Modify: `docs/02-architecture.md` (§2.6 code map: add `TileOrder.swift`; the stored preferences in §2.4)
- Modify: `docs/04-security.md` P6 and `docs/06-operations.md` near line 176 (`tileOrder` among the corrupt-preference checks)

- [ ] **Step 1: Update the manual** in both files:
  - **Numbering** paragraph becomes: "**Numbering.** Logical spaces are numbered 1, 2, 3… in tile order. At first that is the order their names first appear: the main display's Spaces come first, from left to right as in Mission Control, followed by names that only other displays have. After that the order is the app's own: you change it in Manage displays and spaces, a new logical space goes at the end, and reordering Spaces in Mission Control doesn't move the tiles."
  - In Manage displays and spaces, after the "Drag a Space onto "Not assigned"" paragraph, add: "**Drag a tile name onto another** to swap the two columns, with all their Spaces; the menu bar tiles follow. Only the app's order changes: Mission Control keeps its own order and desktop numbers."
  - In the **Disconnected displays** paragraph, add after the first sentence: "Their Spaces line up under the columns of their logical spaces, with an empty cell where a display has none."
  - In the Undo paragraph, change "a drag or a Forget" to "a drag, a swap or a Forget".
  - Shortcuts list: add "**Drag a tile name onto another in Manage displays and spaces:** swap the two logical spaces."

- [ ] **Step 2: Update the other docs** listed above so they state the same rule. Requirements line 155 ("reordering Spaces" out of scope) stays: macOS Spaces still aren't reordered.

- [ ] **Step 3: Run the tests**

Run: `swift test`
Expected: all pass, `UserManualTests` included.

- [ ] **Step 4: Commit**

```bash
git add docs Sources/NavspacesCore/UserManual.swift
git commit -m "Docs: tile order and swapping logical spaces"
```

- [ ] **Step 5: Final check before the PR**

Run: `swift test && scripts/bundle.sh 0.1.0 && scripts/security-check.sh build/Navspaces.app && scripts/source-check.sh`
Expected: all succeed. Then push `tile-order` and open a PR into `dev`.
