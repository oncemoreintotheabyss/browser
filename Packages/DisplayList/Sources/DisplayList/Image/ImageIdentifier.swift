/// An opaque name for a decoded image.
///
/// The display list never holds pixels. Whoever produces the list chooses
/// the identifiers, and hands the consumer a table from identifier to image
/// alongside the list. Encodes as a bare number.
public struct ImageIdentifier: RawRepresentable, Sendable, Hashable, Codable {
  /// The number that names the image.
  public var rawValue: UInt64

  /// Creates an identifier from its number.
  public init(rawValue: UInt64) {
    self.rawValue = rawValue
  }
}
