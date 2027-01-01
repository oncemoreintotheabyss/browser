/// The computed value of `border-spacing`: how far apart a table's cells
/// are, in CSS pixels, when their borders are separate.
///
/// [CSS Tables 3, `border-spacing`](https://drafts.csswg.org/css-tables-3/#border-spacing-property)
///
/// In JSON: `[horizontal, vertical]`.
public struct BorderSpacing: Sendable, Hashable {
  /// Between columns, and before the first and after the last.
  public var horizontal: Double

  /// Between rows, and before the first and after the last.
  public var vertical: Double

  /// The initial value.
  public static let zero = Self(horizontal: 0, vertical: 0)

  public init(horizontal: Double, vertical: Double) {
    self.horizontal = horizontal
    self.vertical = vertical
  }
}

extension BorderSpacing: Codable {
  public init(from decoder: any Decoder) throws {
    let pair = try PairCoding.decode(Double.self, from: decoder)
    self.init(horizontal: pair.first, vertical: pair.second)
  }

  public func encode(to encoder: any Encoder) throws {
    try PairCoding.encode(horizontal, vertical, to: encoder)
  }
}
