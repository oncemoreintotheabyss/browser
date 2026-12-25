/// The resolved slots of an Intl.NumberFormat that PartitionNumberPattern
/// writes a number by.
public struct NumberFormatOptions: Hashable, Sendable {
  /// The locale whose data is used, a language tag without extensions.
  public var locale: String
  public var numberingSystem: String
  public var style: NumberStyle
  public var signDisplay: NumberSignDisplay
  public var grouping: NumberGrouping
  public var digitOptions: NumberDigitOptions

  public init(
    locale: String, numberingSystem: String, style: NumberStyle, signDisplay: NumberSignDisplay,
    grouping: NumberGrouping, digitOptions: NumberDigitOptions
  ) {
    self.locale = locale
    self.numberingSystem = numberingSystem
    self.style = style
    self.signDisplay = signDisplay
    self.grouping = grouping
    self.digitOptions = digitOptions
  }
}

/// What a formatted number is: Intl.NumberFormat's `style` option, of the
/// styles written so far.
public enum NumberStyle: Hashable, Sendable {
  /// An amount of money, with the currency's slots.
  case currency(CurrencyFormatOptions)
  case decimal
  case percent
}
