# Simple Entertainment List

A tiny macOS app for tracking what you want to read or watch next — books, movies, and shows in one list.

## Features

- Add a title and give it any tags you like — `sports`, `audiobook`, `with dad`. No fixed categories.
- Click a tag to filter the list; sort by newest, oldest, title, or how much is left; optionally group by tag
- Add parts under any item when you want to be specific — "episode 4", "chapter 9", "pages 40–80". Optional, and no daily quota.
- Check items off as you finish them — they move to a Finished section
- Click any title, tag line, or part to edit it in place
- Native SwiftUI app, warm paper-and-ink theme with light/dark mode support

## Requirements

- macOS 14+
- Swift 5.9+

## Building & Running

```sh
swift build
swift run
```

Data is stored locally in `~/Library/Application Support/SimpleEntertainmentList/items.json` — never committed to this repo.
