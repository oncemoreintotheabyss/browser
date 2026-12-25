/// One piece of a formatted relative time, as Intl.RelativeTimeFormat's
/// `formatToParts` gives it: a literal, or a piece of the number with the
/// unit it counts.
public struct RelativeTimeFormatPart: Hashable, Sendable {
  public let type: NumberFormatPartType
  public let value: String
  /// The unit, for a piece of the number; nil for a literal.
  public let unit: RelativeTimeUnit?

  public init(type: NumberFormatPartType, value: String, unit: RelativeTimeUnit?) {
    self.type = type
    self.value = value
    self.unit = unit
  }
}
