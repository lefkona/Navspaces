# Tile order: swap logical spaces in the Manage window

## Intent

The owner wants to choose the order of the tiles in the menu bar themselves,
for example Home, Music, Tech → Home, Tech, Music, without touching Mission
Control. The order belongs to the app alone: it is stored in the app's own
preferences, and reordering Spaces in Mission Control must not move the tiles.
Mission Control's order and the tile order may differ, and that is fine.

## Goals

- In Manage displays and spaces, drag a column heading (the tile with the
  logical space's name) onto another column heading: the two columns swap
  places. Every Space in a column, on every display, goes with it.
- The menu bar item and the floating bar show the same order as the grid.
- Reordering Spaces in Mission Control never changes the tile order. The grid
  still shows each Space under its logical space, with its new Desktop number.
- Command-Z undoes a swap; Shift-Command-Z redoes it.
- The disconnected displays' bars line up under the grid's columns too: each of
  their Spaces sits in the column of its logical space, so a swap moves them
  along. Mission Control's order doesn't matter to the owner (they don't use
  Control-arrow); its desktop numbers stay visible on every cell.

## Non-goals

- Moving or reordering the real Spaces in macOS (needs private write APIs, out
  of scope in `docs/01-requirements.md`).
- Dragging a column to an arbitrary position (insert). A drop always swaps two.
- Reordering full-screen Spaces, or the order of the disconnected displays' bars
  among themselves.

## Anti-goals

- Any new system API, private call or entitlement. The feature only reads and
  writes the app's own preferences.
- A heading that is harder to click: a quick click still switches every display,
  double-click and Control-click still rename.

## Approaches considered

- **A. Store the whole tile order (picked by the owner).** A list of logical
  spaces in tile order, kept in preferences. New logical spaces are appended.
  Mission Control changes leave the list alone.
- **B. Store only the swaps, on top of Mission Control's order.** Dropped: after
  a Mission Control reorder the swaps would apply to a different base order, so
  the tiles would move.
- **C. Type a position number per tile.** Dropped: a different interaction from
  the drag-and-swap the owner described.

## Design

**What is stored.** A new preference, `tileOrder`: an array of strings, one per
logical space, in tile order. Each entry is the column's *order key*:

- A logical space with a name the user gave it: its `Column.key` (the folded
  name, plus the counter for a second Space with the same name on one display).
- A logical space nobody named ("Desktop N"): `"space:"` plus its Space's
  `nameKey`. The default name follows the desktop number, which changes when
  the Space moves in Mission Control; the Space's own key does not. *(My call,
  proposed to the owner and not objected to.)*

The stored array is type-checked and capped like the other preferences
(at most 256 entries, each of bounded length); anything malformed is ignored.

**Applying it.** `LogicalSpaces` takes the stored order. Columns whose order key
is in it are sorted by their place there; columns not in it follow, in today's
natural order (main display first, Mission Control order). Numbers (1, 2, 3…)
are given after sorting, so tile numbers follow the new order. Full-screen
Spaces stay after the logical spaces, as now. This is pure logic in
`NavspacesCore`, with unit tests.

**Recording new logical spaces.** When a refresh finds logical spaces that the
stored order doesn't have, they are appended (in natural order) and the
preference is saved. So the first run stores today's order, and later Mission
Control changes don't move anything. Entries for logical spaces that no longer
exist stay in the list (an unplugged display's names come back in place) and
are skipped when sorting; when the list is full, the oldest entries that
match no current logical space are dropped first.

**Renaming keeps the place.** Renaming a logical space (its heading) moves its
entry to the new order key, unless the new key already has an entry (the rename
merges it into an existing logical space, which keeps its own place). Naming an
unnamed logical space likewise carries its `space:` entry to the new name.
Undo restores the previous order along with the names. Renaming a single
Space so that it leaves its column and starts a new logical space puts that
new one at the end.

**The drag.** The heading tile in the "Tile name" row gets press handling
like the Spaces' tiles (the existing `track` helper): a quick click switches
every display, double-click or Control-click renames, and press-and-drag
shows a moving copy of the tile. While the pointer is over another heading
tile, that tile is lit up; dropping there swaps the two entries in the stored
order and redraws. Dropping anywhere else does nothing. The hint line under
the grid explains the drag while it is in progress, and the general hint
mentions it. The swap is registered for undo as "Swap Tiles".

**Disconnected displays' bars line up.** A disconnected display's bar is laid
out like a grid row: its name, then one cell per column, in tile order. A cell
holds that display's Space in the column (`Column.cell(on:)` with the
disconnected display's identifier), or an empty dashed cell when it has none.
The empty cell looks like "Not assigned" but is not a drop target. Spaces of
the bar that belong to no column (shown "–" and "not found", or full-screen)
follow after the columns, as full-screen Spaces do in grid rows. A bar with
no Spaces still says "No Spaces". Dragging a disconnected display's Space onto
its connected display's row works as before. *(The empty-cell look and the
trailing group are my calls.)*

**Unchanged.** Which Spaces belong to which logical space (still worked out
from names), switching, Option-Control drag, tile labels, the disconnected
displays' bars, and the hover column.

**Docs.** Update the numbering rule and the Manage window section in the manual
(`docs/08-user-manual.md` and `UserManual.swift`, kept identical), the
requirements (`docs/01-requirements.md`, the numbering rule and the Manage
window feature), the UI/UX chapter, and the code map in
`docs/02-architecture.md` §2.6 if a file is added.

## Left to the builder

- Where the order key and the sorting live (a small new type in
  `NavspacesCore`, e.g. `TileOrder`, or inside `LogicalSpaces`), and how
  `Preferences` stores it.
- How a rename's order change rides along with the existing `NameChange` undo.
- How the lit-up drop target is drawn (reusing the existing ring is fine).
