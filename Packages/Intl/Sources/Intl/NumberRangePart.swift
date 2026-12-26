/// One piece of a formatted range of numbers, as Intl.NumberFormat's
/// `formatRangeToParts` gives it.
public struct NumberRangePart: Hashable, Sendable {
  public let type: NumberFormatPartType
  public let value: String
  public let source: RangeSource

  public init(type: NumberFormatPartType, value: String, source: RangeSource) {
    self.type = type
    self.value = value
    self.source = source
  }

  /// A number's piece, from one end of the range or from both.
  init(_ part: NumberFormatPart, source: RangeSource) {
    self.init(type: part.type, value: part.value, source: source)
  }
}
