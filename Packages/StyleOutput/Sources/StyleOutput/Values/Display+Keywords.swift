extension Display {
  /// Every `display` value this package can write, with its shortest CSS
  /// spelling, in alphabetical order of spelling.
  ///
  /// [CSS Display 4, section 2, the table of short and full
  /// values](https://drafts.csswg.org/css-display-4/#the-display-properties)
  public static let keywords: [(keyword: String, display: Display)] = [
    ("-webkit-box", .box(outside: .block, inside: .webkitBox, isListItem: false)),
    ("-webkit-inline-box", .box(outside: .inline, inside: .webkitBox, isListItem: false)),
    ("block", .block),
    ("block ruby", .box(outside: .block, inside: .ruby, isListItem: false)),
    ("contents", .contents),
    ("flex", .box(outside: .block, inside: .flex, isListItem: false)),
    ("flow-root", .flowRoot),
    ("flow-root list-item", .box(outside: .block, inside: .flowRoot, isListItem: true)),
    ("grid", .box(outside: .block, inside: .grid, isListItem: false)),
    ("inline", .inline),
    ("inline flow-root list-item", .box(outside: .inline, inside: .flowRoot, isListItem: true)),
    ("inline list-item", .box(outside: .inline, inside: .flow, isListItem: true)),
    ("inline-block", .inlineBlock),
    ("inline-flex", .box(outside: .inline, inside: .flex, isListItem: false)),
    ("inline-grid", .box(outside: .inline, inside: .grid, isListItem: false)),
    ("inline-table", .box(outside: .inline, inside: .table, isListItem: false)),
    ("list-item", .listItem),
    ("none", Display.none),
    ("ruby", .box(outside: .inline, inside: .ruby, isListItem: false)),
    ("ruby-base", .layoutInternal(.rubyBase)),
    ("ruby-base-container", .layoutInternal(.rubyBaseContainer)),
    ("ruby-text", .layoutInternal(.rubyText)),
    ("ruby-text-container", .layoutInternal(.rubyTextContainer)),
    ("run-in", .box(outside: .runIn, inside: .flow, isListItem: false)),
    ("run-in flex", .box(outside: .runIn, inside: .flex, isListItem: false)),
    ("run-in flow-root", .box(outside: .runIn, inside: .flowRoot, isListItem: false)),
    ("run-in flow-root list-item", .box(outside: .runIn, inside: .flowRoot, isListItem: true)),
    ("run-in grid", .box(outside: .runIn, inside: .grid, isListItem: false)),
    ("run-in list-item", .box(outside: .runIn, inside: .flow, isListItem: true)),
    ("run-in ruby", .box(outside: .runIn, inside: .ruby, isListItem: false)),
    ("run-in table", .box(outside: .runIn, inside: .table, isListItem: false)),
    ("table", .box(outside: .block, inside: .table, isListItem: false)),
    ("table-caption", .layoutInternal(.tableCaption)),
    ("table-cell", .layoutInternal(.tableCell)),
    ("table-column", .layoutInternal(.tableColumn)),
    ("table-column-group", .layoutInternal(.tableColumnGroup)),
    ("table-footer-group", .layoutInternal(.tableFooterGroup)),
    ("table-header-group", .layoutInternal(.tableHeaderGroup)),
    ("table-row", .layoutInternal(.tableRow)),
    ("table-row-group", .layoutInternal(.tableRowGroup)),
  ]

  /// The value a CSS spelling from ``keywords`` names.
  public init?(keyword: String) {
    guard let entry = Self.keywords.first(where: { $0.keyword == keyword }) else { return nil }
    self = entry.display
  }

  /// The shortest CSS spelling, or nil for a combination CSS has no spelling
  /// for (a list item with a `flex`, `grid`, or `table` inside).
  public var keyword: String? {
    Self.keywords.first { $0.display == self }?.keyword
  }
}

extension Display: Codable {
  /// Reads a spelling from ``keywords``.
  public init(from decoder: any Decoder) throws {
    let keyword = try decoder.singleValueContainer().decode(String.self)
    guard let display = Self(keyword: keyword) else {
      throw KeywordCoding.unknown(keyword, for: Self.self, in: decoder)
    }
    self = display
  }

  /// Writes the spelling ``keyword`` gives.
  public func encode(to encoder: any Encoder) throws {
    guard let keyword else {
      let context = EncodingError.Context(
        codingPath: encoder.codingPath,
        debugDescription: "CSS has no spelling for \(self)"
      )
      throw EncodingError.invalidValue(self, context)
    }
    try KeywordCoding.encode(keyword: keyword, to: encoder)
  }
}
