/// The database's tables, built up by numbered migrations.
///
/// The database records how many migrations it has had in SQLite's
/// `user_version`. Opening it runs the ones it has not had yet, in order, in
/// one transaction. A migration, once shipped, never changes: a change to the
/// schema is a new migration at the end of the list.
enum SQLiteSchema {
  static let migrations: [String] = [
    history
  ]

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
