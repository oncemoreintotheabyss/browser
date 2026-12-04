/// The SQL that finds pages whose URL or title contains some text.
///
/// Text of three or more characters goes through the trigram index, which
/// finds a substring without reading every page. Shorter text cannot use a
/// trigram index, so it is matched with `LIKE` over the pages table.
struct SQLiteTextMatch {
  /// What to select from, with the pages table named `p`.
  let source: String

  /// The `WHERE` condition, with `?` placeholders for ``values``.
  let condition: String

  let values: [SQLiteValue]

  init(_ matchText: MatchText) {
    let text = matchText.lowercased
    if text.unicodeScalars.count >= 3 {
      source = "pages_search JOIN pages p ON p.id = pages_search.rowid"
      condition = "pages_search MATCH ?"
      values = [.text(Self.phrase(text))]
    } else {
      source = "pages p"
      condition = #"(p.url LIKE ? ESCAPE '\' OR p.title LIKE ? ESCAPE '\')"#
      let pattern = SQLiteValue.text(Self.likePattern(containing: text))
      values = [pattern, pattern]
    }
  }

  /// A `LIKE` pattern, for use with `ESCAPE '\'`, that matches any text
  /// containing `text`.
  static func likePattern(containing text: String) -> String {
    "%\(escapedForLike(text))%"
  }

  /// An FTS5 phrase that matches the text exactly: quoted, with its own
  /// quotes doubled, so no character in it is query syntax.
  private static func phrase(_ text: String) -> String {
    "\"\(text.replacing("\"", with: "\"\""))\""
  }

  /// The text with `LIKE`'s wildcards and the escape character escaped.
  private static func escapedForLike(_ text: String) -> String {
    text
      .replacing(#"\"#, with: #"\\"#)
      .replacing("%", with: #"\%"#)
      .replacing("_", with: #"\_"#)
  }
}
