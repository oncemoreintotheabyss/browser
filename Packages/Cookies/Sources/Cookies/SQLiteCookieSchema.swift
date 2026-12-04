/// The cookie database's tables, built up by numbered migrations.
///
/// The database records how many migrations it has had in SQLite's
/// `user_version`. Opening it runs the ones it has not had yet, in order, in
/// one transaction. A migration, once shipped, never changes: a change to the
/// schema is a new migration at the end of the list.
enum SQLiteCookieSchema {
  static let migrations: [String] = [
    cookies
  ]

  /// One row per cookie, keyed by the fields that identify it (RFC 6265bis,
  /// draft-ietf-httpbis-rfc6265bis-22, 5.7 step 23). Times are seconds since
  /// 1970; text is the cookie's bytes as code points U+0000 to U+00FF,
  /// stored as UTF-8.
  private static let cookies = """
    CREATE TABLE cookies (
      name TEXT NOT NULL,
      domain TEXT NOT NULL,
      is_host_only INTEGER NOT NULL,
      path TEXT NOT NULL,
      value TEXT NOT NULL,
      expiry_time REAL NOT NULL,
      creation_time REAL NOT NULL,
      last_access_time REAL NOT NULL,
      is_persistent INTEGER NOT NULL,
      is_secure_only INTEGER NOT NULL,
      is_http_only INTEGER NOT NULL,
      same_site TEXT NOT NULL,
      PRIMARY KEY (name, domain, is_host_only, path)
    ) WITHOUT ROWID;
    CREATE INDEX cookies_by_domain ON cookies (domain);
    CREATE INDEX cookies_by_expiry_time ON cookies (expiry_time);
    """
}
