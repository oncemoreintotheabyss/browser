/// The value of one axis of a variable font.
public struct FontVariation: Sendable, Hashable, Codable {
  /// The OpenType axis tag as a big-endian number: `wght` is `0x7767_6874`.
  /// This is the axis identifier CoreText uses in its variation
  /// dictionaries.
  public var axis: UInt32

  /// The position on the axis, in the axis's own units.
  public var value: Double

  /// Creates an axis value.
  public init(axis: UInt32, value: Double) {
    self.axis = axis
    self.value = value
  }
}
