# Simple Entertainment List

A small macOS app for tracking what you want to read or watch next — books, movies, shows,
podcasts, whatever — in one list instead of four.

Most "watchlist" apps make you declare up front what kind of thing you're adding, then bury the
list under a schema you didn't ask for. This one has a title, optional tags, and optional parts.
That's the whole model.

## Features

**Freeform tags, not fixed categories.** Add a title and give it any tags you like — `sports`,
`audiobook`, `with dad`, `rewatch`. Tags are normalized to lowercase, so the same tag typed two
ways stays one tag, and a comma-separated list splits into distinct tags with order preserved.
Tags you've used before are remembered and finish themselves as you type: typing `e` against a
saved `ebook` leaves `book` waiting in grey. Only the tag after the last comma is ever completed,
so a half-typed third tag doesn't disturb the two already in the field.

**Optional parts.** Add parts under any item when you want to be specific — "episode 4",
"chapter 9", "pages 40–80". They're just labels, so the same mechanism covers a show's episodes
and a book's chapters without pretending those are different things. There's no daily quota and
no requirement to use them at all: an item is perfectly fine as just a title.

**Filtering and sorting.** Click a tag to filter the list. Sort by newest, oldest, title A–Z, or
most left to do. Optionally group the list by tag.

**Edit in place.** Click any title, tag line, or part to edit it directly — no modal, no detail
pane, no edit mode to toggle.

**Finishing.** Check items off as you finish them and they move to a Finished section rather than
disappearing, so the list doubles as a record of what you got through.

**Native SwiftUI**, with a warm paper-and-ink theme that follows light and dark mode.

## Data

Everything is stored locally, in a plain JSON file:

```
~/Library/Application Support/SimpleEntertainmentList/items.json
```

Nothing is sent anywhere, there's no account, and the file is never committed to this repo.

The model decodes defensively: fields added in later versions fall back to their defaults instead
of failing to decode, and the older shapes still load. Categories used to be a fixed enum before
they became ordinary tags, and parts used to be show-specific "episodes" — both migrate on read,
so an existing `items.json` keeps working across those changes rather than starting over.

## Requirements

- macOS 14+
- Swift 5.9+

## Building & running

```sh
swift build
swift run
```

`./build.sh` does a release build, bundles `SimpleEntertainmentList.app` with its icon, and
installs it to `/Applications/Simple Entertainment List.app`.

## Project layout

| File | Role |
|---|---|
| `Models.swift` | `Item` / `Part` / tag normalization, plus the legacy-shape decoding |
| `Store.swift` | Persistence and every mutation (add, rename, retag, finish, delete, parts) |
| `ContentView.swift` | The list, sort/filter/group controls |
| `ItemRowView.swift` | A single item, its tag line, and its parts |
| `EditableText.swift` | Click-to-edit text used by titles, tags, and parts |
| `TagCompletion.swift` | Inline grey-text completion for the tag field |
| `TagPickerMenu.swift` | Picking from tags you've already used |
| `Theme.swift` | The paper-and-ink palette |
