/// Everything the browser remembers between launches: history, bookmarks,
/// the last session, settings, site icons, zoom levels, ended downloads, and
/// which page actions are on.
///
/// Every store is `Sendable` and every method is `async`, so a store can be
/// used from any actor. ``SQLiteBrowserDataStore`` keeps it in a file;
/// ``InMemoryBrowserDataStore`` keeps it until it is released, for tests and
/// for anything that must leave nothing behind.
public protocol BrowserDataStore:
  BookmarkStore, DownloadStore, HistoryStore, IconStore, PageActionStore, SessionStore,
  SettingsStore, ZoomStore
{}
