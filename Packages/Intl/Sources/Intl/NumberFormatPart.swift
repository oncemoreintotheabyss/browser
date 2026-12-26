/// One piece of a formatted number, as Intl.NumberFormat's `formatToParts`
/// gives it.
public struct NumberFormatPart: Hashable, Sendable {
  public let type: NumberFormatPartType
  public let value: String

  public init(type: NumberFormatPartType, value: String) {
    self.type = type
    self.value = value
  }
}

/// The kinds of piece a formatted number has, each raw value the `type`
/// `formatToParts` writes.
public enum NumberFormatPartType: String, Hashable, Sendable {
  case approximatelySign
  case compact
  case currency
  case decimal
  case exponentInteger
  case exponentMinusSign
  case exponentSeparator
  case fraction
  case group
  case infinity
  case integer
  case literal
  case minusSign
  case nan
  case percentSign
  case plusSign
  case unit
}
