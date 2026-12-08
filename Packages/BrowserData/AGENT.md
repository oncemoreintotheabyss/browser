# BrowserData

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

What the browser remembers between launches: history, bookmarks, the last session's windows and tabs, settings, site icons, and zoom levels, as plain `Sendable` values, and a store that keeps them.
It knows nothing of the UI or of any engine: it depends on no package in this repo, and a saved tab names its engine only by an identifier string.
It does not decide when to record or save anything; that is the UI's job.

## Contract

Exposed:

- Models: `HistoryVisit`, `VisitedPage`, `BookmarkItem` (with `Kind`: `folder` or `bookmark(URL)`), `BookmarkNode`, `SavedSession`, `SavedWindow`, `SavedTab`, `BrowserSettings`, `SearchProvider` (with `builtIn`: DuckDuckGo, Bing, Brave Search).
- Store protocols: `HistoryStore`, `BookmarkStore`, `IconStore`, `SessionStore`, `SettingsStore`, `ZoomStore`, and `BrowserDataStore`, which is all six. Every method is `async throws` and every store is `Sendable`, so a store is usable from any actor.
- Stores: `SQLiteBrowserDataStore(url:)`, the real one, one database file; `InMemoryBrowserDataStore()`, which behaves the same and forgets everything when released, for other packages' tests.
- Errors: `BrowserDataError` for requests that do not fit what is stored (a missing bookmark item, a bookmark used as a folder, a folder moved into itself); `SQLiteError` for the database.

Consumed: Foundation and the SDK's `SQLite3` module. Nothing else.

## Conformance

No upstream suite. Every store test is parameterized over both stores (`StoreKind`), so the in-memory store cannot drift from the SQLite one; each SQLite test gets its own database in a temporary folder that is deleted afterwards. JSON documents a test reads are fixtures in `Tests/Fixtures/`.

## Decisions

Newest first.

- Page zoom (issue 509) is remembered per host (`ZoomStore`, a `zoom_levels` table added by a new migration), like site icons; saving a zoom of 1 deletes the row, so only sites someone zoomed are kept. `IconKey` became `SiteKey`, the key both use.
- Site icons (issue 364) are kept one per host (`IconStore`, an `icons` table added by a new migration), as the image file's bytes, replaced whole when a newer one is saved. Per host, not per page: every page of a site shows the same icon in history and bookmarks, and a page never visited (a bookmark) still finds its site's. The host is lowercased; an address without one (`file:`) has no icon. The bytes are not decoded or resized here: this package knows nothing of images, and the UI decodes them at the size it shows. Rejected: per-page icons (one row per history page for the same bytes) and keeping the icon's own URL (nothing needs it yet). Icons are never deleted yet, not even when Clear History removes a site's pages.
- The shipped search providers are DuckDuckGo's HTML search, Bing (`https://www.bing.com/search?q={searchTerms}`), and Brave Search (`https://search.brave.com/search?q={searchTerms}`). Each was checked on 2026-12-03 with a plain GET of the template for "swift programming language": each answered 200 with a page of results that named swift.org. Rejected after the same check: Google (answers with a script-only page that has no results without JavaScript), Ecosia (403), Startpage and Mojeek (a captcha page). A browser with JavaScript would get Google results, but the list is meant to work for a GET, as the Swift engine will do.
- `SearchProvider` moved here from `BrowserUI`, unchanged except for `Codable` and `Hashable`, because it is now a stored setting and this package cannot depend on `BrowserUI`.
- `BrowserSettings` decodes each missing key as its default (custom `init(from:)`), so settings saved by an older version still load when a setting is added. A `homeURL` saved as `null` stays `nil` (start empty); only a missing key takes the default. Defaults: home page `https://example.com/` (what the app used before), DuckDuckGo, and restore the last session on launch, because milestone A-5 is "survives a relaunch".
- The session and the settings are each one JSON document in a `documents` table, replaced whole on save. They are small, always read and written whole, and their shape will grow; a JSON document gains a field without a migration. Rejected: tables for windows and tabs (a session is never queried, only saved and loaded).
- Bookmarks are one table of items, folders having no URL, ordered within a folder by a dense `position` that is rewritten for the folder's items on every insert or move. Bookmark collections are small (hundreds to a few thousand), so rewriting a folder's positions is cheap and keeps the order exact. Deleting a folder deletes what is in it (`ON DELETE CASCADE`). Moving a folder into itself or a folder inside it throws `BrowserDataError.folderMovedIntoItself`. Rejected: fractional positions (exactness drifts) and a linked list (every read becomes a walk).
- History is two tables: `pages` (one row per URL, with title, visit count, last visit, and an `address_key`) and `visits` (one row per visit). The count and last visit are kept on the page so suggestions are ranked without counting visits each keystroke. A page whose last visit is deleted is deleted.
- Suggestions: pages whose address, without scheme and `www.`, starts with the text come first (an indexed range query on `address_key`), then pages whose URL or title contains it; each group by visit count, then last visit. Text of three or more characters is found through an FTS5 trigram index (external content, kept in step by triggers), which finds substrings without reading every row; shorter text is matched with `LIKE` over `pages`. Typed text is matched literally: it becomes a quoted FTS5 phrase, or an escaped `LIKE` pattern. Measured on this machine (release build) with 300,000 visits to 100,000 pages: a suggestion query took 11 to 14 ms for text matching tens of thousands of pages and under 1 ms for selective text; visit search took 50 to 180 ms for the broadest text (fine for a history window behind a short debounce); most visited under 1 ms.
- Matching is case-insensitive. SQLite's `LIKE` and the trigram tokenizer fold case differently outside ASCII; the in-memory store uses Swift's `lowercased()`. They agree for ASCII, which is what the tests cover.
- Schema changes are numbered migrations (`SQLiteSchema.migrations`), counted in SQLite's `user_version` and run in one transaction when the store opens. A shipped migration never changes. A database from a newer version (a higher `user_version`) is refused rather than opened, so an older build cannot damage it.
- Persistence is the system SQLite, through the SDK's `SQLite3` module, behind a small internal wrapper (`SQLiteConnection`). SQLite: no third-party code (the library ships with macOS and iOS; version 3.54 in the macOS 27.2 SDK, with FTS5 and the trigram tokenizer, which a test checks), indexes and FTS5 for fast prefix and substring search, `user_version` migrations, and a file per test; the cost is a small hand-written wrapper over the C API. Rejected: SwiftData (no dependency, and `ModelActor` works off the main actor, but its models are non-`Sendable` classes, so every result would be copied into `Sendable` values anyway; its predicates compile to `LIKE` at best, with no full-text or trigram index, so substring suggestions over hundreds of thousands of rows would scan; its migrations are tied to `@Model` class versions), and plain files (simplest, but history would be read whole at launch and rewritten on every visit, and search would be a linear scan; fine for the session and settings, wrong for history).
- The SQLite store is an actor owning one connection (`SQLiteConnection`, a non-`Sendable` class only the actor touches), opened in SQLite's multi-thread mode (`SQLITE_OPEN_NOMUTEX`), with WAL journaling and foreign keys on. Rejected: a connection pool (one writer is enough for a browser; the actor serializes calls) and closures sent into a database actor (the store's own methods run on the actor instead, so nothing non-`Sendable` crosses an isolation boundary).
- The store is four small protocols composed into `BrowserDataStore`, not one large one, so a consumer can ask for only what it uses (a history recorder takes `any HistoryStore`) and each implementation splits into one extension per protocol, within lint's type length limit.
- The in-memory store is an actor too, not a `@MainActor` class, so it behaves like the real store under concurrency and other packages' tests exercise the same `await` points.
