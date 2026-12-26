/// A computed `grid-template-areas`: a grid of cells, each the name of the area it belongs to or
/// nil for a null cell (`.`); no rows for `none`. Every row has as many cells, and each name's
/// cells form a rectangle.
///
/// [CSS Grid Layout 2, section 7.3](https://drafts.csswg.org/css-grid-2/#grid-template-areas-property)
///
/// In JSON: `"none"`, or an array of rows, each its cells' names separated by single spaces,
/// `.` for a null cell, such as `["head head", "side ."]`.
public struct GridTemplateAreas: Sendable, Hashable {
  public var rows: [[String?]]

  public init(rows: [[String?]]) {
    self.rows = rows
  }

  /// `none`: no named areas.
  public static let none = Self(rows: [])

  /// Each named area's rows and columns, counted from 0 in the explicit grid.
  public var namedAreas: [String: GridNamedArea] {
    var areas: [String: GridNamedArea] = [:]
    for (row, cells) in rows.enumerated() {
      for case (let column, let name?) in cells.enumerated() {
        guard let area = areas[name] else {
          areas[name] = GridNamedArea(rows: row..<row + 1, columns: column..<column + 1)
          continue
        }
        areas[name] = GridNamedArea(
          rows: min(area.rows.lowerBound, row)..<max(area.rows.upperBound, row + 1),
          columns: min(area.columns.lowerBound, column)..<max(area.columns.upperBound, column + 1))
      }
    }
    return areas
  }
}

/// The tracks a named grid area covers, counted from 0 in the explicit grid.
public struct GridNamedArea: Sendable, Hashable {
  public var rows: Range<Int>
  public var columns: Range<Int>

  public init(rows: Range<Int>, columns: Range<Int>) {
    self.rows = rows
    self.columns = columns
  }
}

extension GridTemplateAreas: Codable {
  /// Reads `"none"` or an array of rows.
  public init(from decoder: any Decoder) throws {
    if let keyword = KeywordCoding.keyword(from: decoder) {
      guard keyword == "none" else {
        throw KeywordCoding.unknown(keyword, for: Self.self, in: decoder)
      }
      self = .none
      return
    }
    let strings = try [String](from: decoder)
    rows = strings.map { row in
      row.split(separator: " ").map { $0 == "." ? nil : String($0) }
    }
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    guard !rows.isEmpty else {
      try KeywordCoding.encode(keyword: "none", to: encoder)
      return
    }
    let strings = rows.map { row in row.map { $0 ?? "." }.joined(separator: " ") }
    try strings.encode(to: encoder)
  }
}
