/// `grid-row`, `grid-column`, and `grid-area` from their longhands' specified values, in the
/// shortest form that reads back the same: CSS Grid Layout 2, section 8.4.
///
/// A line left out copies the line it pairs with when that is a name alone, and is `auto`
/// otherwise; so the last line is left out while it is what it would be filled in with.
enum GridLineSpecifiedSerialization {
  /// The longhands of `name`, in the shorthand's order.
  static func longhandNames(of name: String) -> [String]? {
    switch name {
    case "grid-area": ["grid-row-start", "grid-column-start", "grid-row-end", "grid-column-end"]
    case "grid-column": ["grid-column-start", "grid-column-end"]
    case "grid-row": ["grid-row-start", "grid-row-end"]
    default: nil
    }
  }

  /// The shorthand from its lines, in `longhandNames(of:)`'s order.
  static func shorthandValue(_ lines: [String]) -> String {
    // The line each one pairs with: the start of its axis for an end, the row start for the
    // column start of `grid-area`.
    let pairs = lines.count == 4 ? [0, 0, 0, 1] : [0, 0]
    var kept = lines
    while kept.count > 1 {
      let index = kept.count - 1
      let pair = lines[pairs[index]]
      let filledIn = isName(pair) ? pair : "auto"
      guard kept[index] == filledIn else { break }
      kept.removeLast()
    }
    return kept.joined(separator: " / ")
  }

  /// Whether a line is a `<custom-ident>` alone, not `auto`, a number, or a `span`: only a
  /// number or `span` comes before a space, other than inside an escape (`\31 st`).
  private static func isName(_ line: String) -> Bool {
    let first = line.split(separator: " ").first.map(String.init) ?? line
    return line != "auto" && first != "span" && Int(first) == nil
  }
}
