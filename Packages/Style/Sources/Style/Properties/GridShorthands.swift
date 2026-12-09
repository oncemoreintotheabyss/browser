import StyleOutput

/// `grid-row`, `grid-column`, and `grid-area`: CSS Grid Layout 2, sections
/// 8.4 and 8.5. A line left out is `auto` (it would copy a named start
/// line, which is not covered yet).
enum GridShorthands {
  static let gridColumn = pair(.gridColumnStart, .gridColumnEnd)
  static let gridRow = pair(.gridRowStart, .gridRowEnd)

  /// `<grid-line> [ / <grid-line> ]{0,3}`: row start, column start, row
  /// end, column end.
  static let gridArea = PropertyDefinition(
    longhands: [
      .physical(.gridRowStart), .physical(.gridColumnStart), .physical(.gridRowEnd),
      .physical(.gridColumnEnd),
    ]
  ) { cursor in
    guard let lines = slashSeparatedLines(&cursor, upTo: 4) else { return nil }
    return (0..<4).map { index in
      .specified(index < lines.count ? lines[index] : .gridLine(.auto))
    }
  }

  /// `<grid-line> [ / <grid-line> ]?`.
  private static func pair(_ start: StyleProperty, _ end: StyleProperty) -> PropertyDefinition {
    PropertyDefinition(longhands: [.physical(start), .physical(end)]) { cursor in
      guard let lines = slashSeparatedLines(&cursor, upTo: 2) else { return nil }
      return [.specified(lines[0]), .specified(lines.count > 1 ? lines[1] : .gridLine(.auto))]
    }
  }

  private static func slashSeparatedLines(
    _ cursor: inout ValueCursor, upTo limit: Int
  ) -> [SpecifiedValue]? {
    var lines: [SpecifiedValue] = []
    repeat {
      if !lines.isEmpty {
        guard cursor.next?.tokenKind == .delimiter("/") else { break }
        _ = cursor.consume()
      }
      guard let line = GridProperties.line(&cursor) else { return nil }
      lines.append(line)
    } while lines.count < limit && !cursor.isAtEnd
    return cursor.isAtEnd ? lines : nil
  }
}
