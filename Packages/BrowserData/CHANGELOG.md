# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- Added DownloadStore: ended downloads kept between launches, in both stores.
- Clearing history also deletes the icons of sites no longer in history or bookmarks.
- Added ZoomStore: page zoom remembered per site, in both stores.
- Added IconStore: site icons kept per host, in both stores.
- Sessions and settings: `SavedSession`, `SavedWindow`, `SavedTab` (URL, title, engine identifier), and `BrowserSettings` (home page, search provider, restore on launch), saved and loaded through `SessionStore` and `SettingsStore`. `SearchProvider` lives here now, with a short `builtIn` list.
- Bookmarks: a tree of folders and bookmarks in an order the person chooses, with add, move, rename, delete, lookup by URL, and search, through `BookmarkStore`.
- History: visits and pages, with recent visits, search by text, most visited, address bar suggestions, and deleting one visit, a range, or everything, through `HistoryStore`.
- `SQLiteBrowserDataStore`, kept in one SQLite database file with numbered migrations and a trigram index for substring search, and `InMemoryBrowserDataStore` for tests.
- Generated the BrowserData package.
