/// An opaque name for a font that was loaded from data, such as a web font.
///
/// Like ``ImageIdentifier``: the display list never holds font data.
/// Whoever produces the list chooses the identifiers, and hands the consumer
/// a table from identifier to font data alongside the list. Encodes as a
/// bare number.
public struct FontIdentifier: RawRepresentable, Sendable, Hashable, Codable {
  /// The number that names the font.
  public var rawValue: UInt64

  /// Creates an identifier from its number.
  public init(rawValue: UInt64) {
    self.rawValue = rawValue
  }
}
