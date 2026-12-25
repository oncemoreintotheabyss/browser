/// The digit options SetNumberFormatDigitOptions resolves, which
/// FormatNumericToString rounds and writes a number by: the internal slots
/// of an Intl.NumberFormat or Intl.PluralRules.
///
/// ECMA-402 section 15.1.3: <https://tc39.es/ecma402/#sec-setnfdigitoptions>
public struct NumberDigitOptions: Hashable, Sendable {
  public var minimumIntegerDigits: Int
  public var minimumFractionDigits: Int
  public var maximumFractionDigits: Int
  public var minimumSignificantDigits: Int
  public var maximumSignificantDigits: Int
  public var roundingIncrement: Int
  public var roundingMode: NumberRoundingMode
  public var roundingType: NumberRoundingType
  public var trailingZeroDisplay: NumberTrailingZeroDisplay

  public init(
    minimumIntegerDigits: Int = 1,
    minimumFractionDigits: Int = 0,
    maximumFractionDigits: Int = 3,
    minimumSignificantDigits: Int = 1,
    maximumSignificantDigits: Int = 21,
    roundingIncrement: Int = 1,
    roundingMode: NumberRoundingMode = .halfExpand,
    roundingType: NumberRoundingType,
    trailingZeroDisplay: NumberTrailingZeroDisplay = .auto
  ) {
    self.minimumIntegerDigits = minimumIntegerDigits
    self.minimumFractionDigits = minimumFractionDigits
    self.maximumFractionDigits = maximumFractionDigits
    self.minimumSignificantDigits = minimumSignificantDigits
    self.maximumSignificantDigits = maximumSignificantDigits
    self.roundingIncrement = roundingIncrement
    self.roundingMode = roundingMode
    self.roundingType = roundingType
    self.trailingZeroDisplay = trailingZeroDisplay
  }
}

/// Which digit options round: the fraction digits, the significant digits,
/// or whichever of the two gives the more or the less precise result.
public enum NumberRoundingType: String, Sendable, CaseIterable {
  case fractionDigits
  case lessPrecision
  case morePrecision
  case significantDigits
}

/// Whether an integer keeps the fraction digits its minimum asks for.
public enum NumberTrailingZeroDisplay: String, Sendable, CaseIterable {
  case auto
  case stripIfInteger
}
