import CSSParser

/// `grid-template` from its longhands' specified values: CSS Grid Layout 2, section 7.4.
///
/// Without areas it is the rows, a slash, and the columns, or `none` when both are. With areas,
/// each row's string is written beside its size, which is left out when `auto`; that needs a
/// row for each string and no `repeat()` on either axis, and the shorthand is empty otherwise.
enum GridTemplateSpecifiedSerialization {
  static let longhandNames = ["grid-template-rows", "grid-template-columns", "grid-template-areas"]

  /// The shorthand from its longhands, in `longhandNames`' order.
  static func shorthandValue(_ values: [String]) -> String {
    let (rows, columns, areas) = (values[0], values[1], values[2])
    guard areas != "none" else {
      return rows == "none" && columns == "none" ? "none" : "\(rows) / \(columns)"
    }
    let strings = componentValues(areas).compactMap { value -> String? in
      if case .string(let string) = value.tokenKind { string } else { nil }
    }
    guard let rowList = explicitTrackList(rows),
      rowList.flatMap(\.sizes).count == strings.count,
      let rowsWithAreas = withAreas(rowList, strings)
    else { return "" }
    guard columns != "none" else { return rowsWithAreas }
    guard explicitTrackList(columns) != nil else { return "" }
    return "\(rowsWithAreas) / \(columns)"
  }

  /// Each row's line names, then its string and its size unless that is `auto`.
  private static func withAreas(
    _ rows: [SpecifiedTrackListComponent], _ strings: [String]
  ) -> String? {
    var parts: [String] = []
    var strings = strings[...]
    for component in rows {
      switch component {
      case .lineNames(let names): parts.append(GridSerialization.lineNames(names))
      case .size(let size):
        guard let string = strings.popFirst() else { return nil }
        parts.append(CSSSerialization.string(string))
        if size != .breadth(.auto) {
          guard let size = GridTrackListSpecifiedSerialization.size(size) else { return nil }
          parts.append(size)
        }
      case .repetition: return nil
      }
    }
    return parts.joined(separator: " ")
  }

  /// A longhand's text read back as an `<explicit-track-list>`, or nil when it has a
  /// `repeat()` or is `none`.
  private static func explicitTrackList(_ text: String) -> [SpecifiedTrackListComponent]? {
    var cursor = ValueCursor(componentValues(text))
    guard let list = GridTrackListGrammar.explicitTrackList(&cursor), cursor.isAtEnd else {
      return nil
    }
    return list
  }

  private static func componentValues(_ text: String) -> [CSSComponentValue] {
    var parser = CSSSyntaxParser(text)
    return parser.parseComponentValueList()
  }
}
