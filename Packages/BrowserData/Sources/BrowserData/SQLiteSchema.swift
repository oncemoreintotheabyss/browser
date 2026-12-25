/// The database's tables, built up by numbered migrations.
///
/// The database records how many migrations it has had in SQLite's
/// `user_version`. Opening it runs the ones it has not had yet, in order, in
/// one transaction. A migration, once shipped, never changes: a change to the
/// schema is a new migration at the end of the list.
enum SQLiteSchema {
  static let migrations: [String] = [
    history,
    bookmarks,
    documents,
    icons,
    zoomLevels,
    pageActions,
    bookmarkTypes,
  ]

  /// Each bookmark's type and when it was added. The bookmarks from before
  /// become plain ones with no date. Likes and pages to read later are in no
  /// folder, and their `position` means nothing.
  private static let bookmarkTypes = """
    ALTER TABLE bookmark_items ADD COLUMN type TEXT NOT NULL DEFAULT 'bookmark';
    ALTER TABLE bookmark_items ADD COLUMN added_at REAL;
    """

  /// Page actions, one row per page and action that is on.
  private static let pageActions = """
    CREATE TABLE page_actions (
      url TEXT NOT NULL,
      action TEXT NOT NULL,
      PRIMARY KEY (url, action)
    ) WITHOUT ROWID;
    """

  /// Page zoom, one level per host. A site at zoom 1 has no row.
  private static let zoomLevels = """
    CREATE TABLE zoom_levels (
      host TEXT PRIMARY KEY,
      zoom REAL NOT NULL
    );
    """

  /// Site icons, one per host, as the image file's bytes.
  private static let icons = """
    CREATE TABLE icons (
      host TEXT PRIMARY KEY,
      data BLOB NOT NULL,
      saved_at REAL NOT NULL
    );
    """

  /// Small values saved whole, as JSON, under a name: the session and the
  /// settings. A JSON document can gain fields without a migration.
  private static let documents = """
    CREATE TABLE documents (
      name TEXT PRIMARY KEY,
      json BLOB NOT NULL
    );
    """

  /// Bookmarks and folders in one table. A folder has no URL. `position`
  /// orders the items within a folder; deleting a folder deletes its items.
  private static let bookmarks = """
    CREATE TABLE bookmark_items (
      id TEXT PRIMARY KEY,
      folder_id TEXT REFERENCES bookmark_items (id) ON DELETE CASCADE,
      url TEXT,
      title TEXT NOT NULL,
      position INTEGER NOT NULL
    );
    CREATE INDEX bookmark_items_by_folder ON bookmark_items (folder_id, position);
    CREATE INDEX bookmark_items_by_url ON bookmark_items (url);
    """

  /// Pages and their visits, and a trigram full-text index over each page's
  /// URL and title for substring search.
  ///
  /// A page's visit count and last visit are kept on the page, so
  /// suggestions can be ranked without counting visits on every keystroke.
  /// `address_key` is the address lowercased without its scheme or `www.`,
  /// indexed for "starts with" suggestions.
  private static let history = """
    CREATE TABLE pages (
      id INTEGER PRIMARY KEY,
      url TEXT NOT NULL UNIQUE,
      address_key TEXT NOT NULL,
      title TEXT NOT NULL,
      visit_count INTEGER NOT NULL,
      last_visited_at REAL NOT NULL
    );
    CREATE INDEX pages_by_address_key ON pages (address_key);
    CREATE INDEX pages_by_visit_count ON pages (visit_count DESC, last_visited_at DESC);

    CREATE TABLE visits (
      id INTEGER PRIMARY KEY,
      page_id INTEGER NOT NULL REFERENCES pages (id) ON DELETE CASCADE,
      visited_at REAL NOT NULL
    );
    CREATE INDEX visits_by_time ON visits (visited_at);
    CREATE INDEX visits_by_page ON visits (page_id);

    CREATE VIRTUAL TABLE pages_search USING fts5 (
      url, title, content = 'pages', content_rowid = 'id', tokenize = 'trigram'
    );
    CREATE TRIGGER pages_search_insert AFTER INSERT ON pages BEGIN
      INSERT INTO pages_search (rowid, url, title) VALUES (new.id, new.url, new.title);
    END;
    CREATE TRIGGER pages_search_delete AFTER DELETE ON pages BEGIN
      INSERT INTO pages_search (pages_search, rowid, url, title)
        VALUES ('delete', old.id, old.url, old.title);
    END;
    CREATE TRIGGER pages_search_update AFTER UPDATE OF url, title ON pages BEGIN
      INSERT INTO pages_search (pages_search, rowid, url, title)
        VALUES ('delete', old.id, old.url, old.title);
      INSERT INTO pages_search (rowid, url, title) VALUES (new.id, new.url, new.title);
    END;
    """
}
