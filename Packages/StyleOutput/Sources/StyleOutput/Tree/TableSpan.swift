/// How many columns and rows of a table a cell takes: a `td` or `th`
/// element's `colspan` and `rowspan`. For a `col` or `colgroup` element,
/// `columns` is how many columns its `span` describes, and `rows` is 1.
///
/// [HTML Standard, section 4.9.12.1](https://html.spec.whatwg.org/multipage/tables.html#forming-a-table)
///
/// In JSON: `{ "columns": 2, "rows": 3 }`, either left out when it is 1, and
/// `"rows": 0`, as in HTML, for every row left.
public struct TableSpan: Sendable, Hashable {
  /// From 1 to 1000.
  public var columns: Int

  /// From 1 to 65534, or nil for a cell that takes every row left in its
  /// row group (`rowspan=0`).
  public var rows: Int?

  /// One column and one row: what a cell takes when nothing says otherwise.
  public static let single = Self(columns: 1, rows: 1)

  public init(columns: Int, rows: Int?) {
    self.columns = columns
    self.rows = rows
  }
}

extension TableSpan: Codable {
  private enum CodingKeys: String, CodingKey {
    case columns
    case rows
  }

  public init(from decoder: any Decoder) throws {
    try UnknownKeys.reject(in: decoder) { CodingKeys(rawValue: $0) != nil }
    let container = try decoder.container(keyedBy: CodingKeys.self)
    let rows = try container.decodeIfPresent(Int.self, forKey: .rows) ?? 1
    self.init(
      columns: try container.decodeIfPresent(Int.self, forKey: .columns) ?? 1,
      rows: rows == 0 ? nil : rows)
  }

  public func encode(to encoder: any Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    if columns != 1 { try container.encode(columns, forKey: .columns) }
    if rows != 1 { try container.encode(rows ?? 0, forKey: .rows) }
  }
}
