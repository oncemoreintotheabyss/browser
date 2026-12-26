import StyleOutput

/// `grid-template-areas`: `none | <string>+`, each string a row of cells (CSS Grid Layout 2,
/// section 7.3).
enum GridTemplateAreasGrammar {
  static func value(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    if cursor.consumeKeyword("none") { return .gridTemplateAreas(.none) }
    var rows: [String] = []
    while case .string(let row) = cursor.next?.tokenKind {
      _ = cursor.consume()
      rows.append(row)
    }
    return areas(rows: rows).map(SpecifiedValue.gridTemplateAreas)
  }

  /// The areas the strings make, or nil when one has a character that is neither a name nor a
  /// `.`, they have different numbers of cells, or a name's cells are not a rectangle.
  static func areas(rows strings: [String]) -> GridTemplateAreas? {
    var rows: [[String?]] = []
    for string in strings {
      guard let cells = cells(of: string) else { return nil }
      rows.append(cells)
    }
    guard let columns = rows.first?.count, columns > 0, rows.allSatisfy({ $0.count == columns })
    else { return nil }
    let areas = GridTemplateAreas(rows: rows)
    for (name, area) in areas.namedAreas {
      for row in area.rows {
        for column in area.columns where rows[row][column] != name { return nil }
      }
    }
    return areas
  }

  /// A row's cells, section 7.3.1: a run of name code points is a named cell, a run of `.` a
  /// null cell, and white space separates them.
  private static func cells(of row: String) -> [String?]? {
    var cells: [String?] = []
    var scalars = row.unicodeScalars[...]
    while let first = scalars.first {
      if [" ", "\t", "\n", "\r", "\u{C}"].contains(first) {
        scalars.removeFirst()
      } else if first == "." {
        scalars = scalars.drop { $0 == "." }
        cells.append(nil)
      } else if isNameCodePoint(first) {
        let name = scalars.prefix(while: isNameCodePoint)
        scalars = scalars.dropFirst(name.count)
        cells.append(String(String.UnicodeScalarView(name)))
      } else {
        return nil
      }
    }
    return cells
  }

  /// CSS Syntax 3, section 4.2: a letter, digit, `_`, `-`, or a non-ASCII code point.
  private static func isNameCodePoint(_ scalar: Unicode.Scalar) -> Bool {
    switch scalar {
    case "a"..."z", "A"..."Z", "0"..."9", "_", "-": true
    default: scalar.value >= 0x80
    }
  }
}
