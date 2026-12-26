# BrowserData

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

What the browser remembers between launches: history, bookmarks, the last session's windows and tabs, settings, site icons, zoom levels, ended downloads, and which page actions are on, as plain `Sendable` values, and a store that keeps them.
It knows nothing of the UI or of any engine: it depends on no package in this repo, and a saved tab names its engine only by an identifier string.
It does not decide when to record or save anything; that is the UI's job.

## Contract

Exposed:

- Models: `DownloadRecord`, `HistoryVisit`, `VisitedPage`, `BookmarkItem` (with `Kind`: `folder` or `bookmark(URL)`, and `BookmarkType`: a plain bookmark, a like, or a page to read later), `BookmarkNode`, `SavedSession`, `SavedWindow`, `SavedTab`, `SavedDrawers`, `BrowserSettings` (with `drawers`, a `DrawerSettings` using `ThumbnailStyle` and `ActionColoring`, a `FlaggedPageCover`, and `reader`, a `ReaderSettings`), `SearchProvider` (with `builtIn`: DuckDuckGo, Bing, Brave Search).
- Store protocols: `HistoryStore`, `BookmarkStore`, `IconStore`, `SessionStore`, `SettingsStore`, `ZoomStore`, `DownloadStore`, `PageActionStore`, and `BrowserDataStore`, which is all of them.
  Every method is `async throws` and every store is `Sendable`, so a store is usable from any actor.
- Stores: `SQLiteBrowserDataStore(url:)`, the real one, one database file; `InMemoryBrowserDataStore()`, which behaves the same and forgets everything when released, for other packages' tests.
- Errors: `BrowserDataError` for requests that do not fit what is stored (a missing bookmark item, a bookmark used as a folder, a folder moved into itself, a like put in a folder); `SQLiteError` for the database.

Consumed: Foundation and the SDK's `SQLite3` module.
Nothing else.

## Conformance

No upstream suite.
Every store test is parameterized over both stores (`StoreKind`), so the in-memory store cannot drift from the SQLite one; each SQLite test gets its own database in a temporary folder that is deleted afterwards.
JSON documents a test reads are fixtures in `Tests/Fixtures/`.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
