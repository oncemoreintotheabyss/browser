import StyleOutput

/// `grid-row`, `grid-column`, and `grid-area`: CSS Grid Layout 2, sections
/// 8.4 and 8.5. A line left out copies the line it pairs with when that is
/// a name alone, and is `auto` otherwise.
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
    guard var lines = slashSeparatedLines(&cursor, upTo: 4) else { return nil }
    // Column start and row end pair with row start, column end with column start.
    let pairs = [0, 0, 0, 1]
    while lines.count < 4 {
      lines.append(leftOut(pairingWith: lines[pairs[lines.count]]))
    }
    return lines.map(DeclaredValue.specified)
  }

  /// `<grid-line> [ / <grid-line> ]?`.
  private static func pair(_ start: StyleProperty, _ end: StyleProperty) -> PropertyDefinition {
    PropertyDefinition(longhands: [.physical(start), .physical(end)]) { cursor in
      guard let lines = slashSeparatedLines(&cursor, upTo: 2) else { return nil }
      let end = lines.count > 1 ? lines[1] : leftOut(pairingWith: lines[0])
      return [.specified(lines[0]), .specified(end)]
    }
  }

  /// A line left out: a copy of the line it pairs with when that is a name alone, else `auto`
  /// (section 8.4).
  private static func leftOut(pairingWith line: SpecifiedValue) -> SpecifiedValue {
    if case .gridLine(.named(_, line: nil)) = line { return line }
    return .gridLine(.auto)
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
