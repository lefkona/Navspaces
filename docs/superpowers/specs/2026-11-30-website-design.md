# Navspaces website: design

Date: 30 Nov 2026. Status: proposed.

## Intent

A public home for Navspaces at **lefkona.com/navspaces**, in the look of lefkona.com. Two kinds of visitor: people who want to use the app (they will download it once there is a release) and developers (they build it from source). Content comes from `README.md` and `docs/08-user-manual.md`.

## Goals

- A product page that says what Navspaces does, shows it with the manual's pictures, and offers the two ways to get it: **Download the app: Coming soon**, and **Source code** linking to https://github.com/lefkona/Navspaces.
- The full user manual as a web page.
- Same look as lefkona.com: its fonts, palette (navy, amber, the five stripes), spacing and type scale.

## Non-goals

- No download hosting yet, no release work.
- No change to the app or its in-app manual.
- No change to the lefkona.com home page: its Apps section already has a Navspaces card linking to `/navspaces` (added 30 Nov 2026).

## Anti-goals

- No trackers, analytics, cookies, external fonts or any request to another site (the home page promises this; Navspaces itself has no network access).
- No build step, no generator, no JavaScript framework.
- A web manual that says something the app doesn't do.

## Constraints

- lefkona.com is GitHub Pages from `lefkona/website`, branch `main`, folder `/`, one hand-written `index.html` with inline CSS and self-hosted fonts in `fonts/`. Pages can only serve `/navspaces` from that repository, so the pages go in a `navspaces/` folder there. The Navspaces repository is not touched except for this document.
- The manual's pictures (`docs/images/*.svg`) are generated from the app and carry a dark-mode variant (`prefers-color-scheme`). lefkona.com is light only (`color-scheme: light`).

## Approaches

- **A. Two hand-written pages** (picked): a product page and a manual page, plain HTML sharing one stylesheet, like the home page. Manual updates are a hand copy.
- B. One long page with the overview and the whole manual: fewest files, but the download and source links get buried and the page reads as a wall of text.
- C. Let GitHub Pages render the Markdown manual: easiest to update, but brings in a layout system the site doesn't use and less control over the look.

Picked A because it matches how lefkona.com is made and keeps the product page short.

## Design

Files added to `lefkona/website`:

| File | Purpose |
|---|---|
| `navspaces/index.html` | Product page, served at lefkona.com/navspaces/ |
| `navspaces/manual/index.html` | User manual, served at lefkona.com/navspaces/manual/ |
| `navspaces/navspaces.css` | Styles shared by both pages (the home page keeps its inline CSS) |
| `navspaces/images/*.svg` | The seven manual pictures from `docs/images/` with their dark-mode block removed, plus the app icon from `Assets/AppIcon.svg` |

`README.md` of `lefkona/website` gets the new files in its table and a note on updating the manual.

**Both pages:** the stripes band on top; the header with the Lefkona logo (links to lefkona.com) and a nav: Overview, Manual, Source code (GitHub); fonts from `../fonts/`; favicon `../favicon.svg`; title, description, canonical and Open Graph tags; no JavaScript. Footer: navy with stripes like the home page, "Navspaces is open source under the MIT License. © 2026 Kamil Ośródka", a link back to lefkona.com. Works from 320 px wide up.

**Product page, top to bottom:**

1. Hero: app icon, "Navspaces", the pitch from the home page's Navspaces card ("Switch macOS Spaces across all your displays with one click, right from the menu bar."), two actions: a disabled-looking "Download for Mac: coming soon" (not a link) and "Source code on GitHub". A line under it: "For macOS 26 and 27."
2. The menu bar picture (`quick-start-menu-bar.svg`), large.
3. What it does, four short points with pictures where they exist: one tile per logical space; one click switches every display (`quick-start-click.svg`); rest on a tile to see its apps (`quick-start-hover.svg`); a floating bar when macOS hides the item.
4. Private by design: no network access, no third-party code, no auto-update, one permission (Accessibility, only to press your own Switch to Desktop shortcuts), open source.
5. Get Navspaces: download (coming soon) and build from source (Xcode 26, the steps live in the repository; link to GitHub).
6. Link to the manual: "Read the user manual".

**Manual page:** the text of `docs/08-user-manual.md` word for word, every section and picture with the same alt texts. Headings get anchors (`#quick-start` and so on). On wide screens a sticky contents list on the left; on phones the contents list sits above the text. An HTML comment records the Navspaces commit the text was copied from.

**Pictures:** each SVG is copied with its `@media (prefers-color-scheme: dark)` block removed, so it always shows the light look (browsers disagree on whether a picture inside `<img>` follows the page or the Mac), and shown as `<img>` on a white rounded card.

## Calls made (correct any)

- The footer doesn't repeat the company register details (they're still placeholders on the home page); it links back to lefkona.com instead.
- The app icon is shown on the product page; the browser tab uses the Lefkona favicon.
- The web manual is updated by hand when the app's manual changes; the website README says how.
- Delivered as a pull request into `main` of `lefkona/website`, previewed locally first. Merging publishes it. The site is also edited from other sessions, so the work starts from a fresh clone and is synced with `main` again just before the pull request.

## Left to the builder

Wording of the product page's short texts (drawn from the README and manual, nothing the app doesn't do); exact spacing; the contents list's look.
