import CSSParser

/// Numeric grammar productions of CSS Values 4, sections 5 and 6.
extension ValueCursor {
  /// Which values a length or percentage may take.
  struct NumericRange {
    /// Whether a value written as a negative number is allowed. A `calc()`
    /// that may be negative is always allowed: it is clamped when computed
    /// (CSS Values 4, section 10.12).
    var allowsNegative: Bool

    static let all = Self(allowsNegative: true)
    static let nonNegative = Self(allowsNegative: false)
  }

  /// `<length>`, or `<length-percentage>` when `allowsPercentage`.
  ///
  /// A unitless zero is a length (section 6, "for zero lengths the unit
  /// identifier is optional").
  mutating func consumeLength(
    allowsPercentage: Bool,
    range: NumericRange = .all
  ) -> SpecifiedLength? {
    guard let value = next else { return nil }
    let length: SpecifiedLength
    switch value.tokenKind {
    case .dimension(let number, let unitName):
      guard let unit = LengthUnit(unit: unitName) else { return nil }
      guard range.allowsNegative || number.value >= 0 else { return nil }
      length = SpecifiedLength(number.value, unit)
    case .percentage(let number) where allowsPercentage:
      guard range.allowsNegative || number.value >= 0 else { return nil }
      length = .percent(number.value)
    case .number(let number) where number.value == 0:
      length = .zero
    default:
      guard case .length(let calculated) = consumeCalculationValue(peek: value) else {
        return nil
      }
      guard allowsPercentage || calculated.percentage == nil else { return nil }
      return calculated
    }
    position += 1
    return length
  }

  /// `<number>`.
  mutating func consumeNumber(range: NumericRange = .all) -> Double? {
    guard let value = next else { return nil }
    if case .number(let number) = value.tokenKind {
      guard range.allowsNegative || number.value >= 0 else { return nil }
      position += 1
      return number.value
    }
    guard case .number(let calculated) = consumeCalculationValue(peek: value) else {
      return nil
    }
    return range.allowsNegative ? calculated : max(calculated, 0)
  }

  /// `<integer>`: a number token with the integer flag, or a `calc()`
  /// rounded to the nearest integer (section 10.9.1).
  mutating func consumeInteger() -> Int? {
    guard let value = next else { return nil }
    if case .number(let number) = value.tokenKind {
      guard number.isInteger, let integer = Int(exactly: number.value) else { return nil }
      position += 1
      return integer
    }
    guard case .number(let calculated) = consumeCalculationValue(peek: value),
      calculated.isFinite
    else { return nil }
    return Int(calculated.rounded())
  }

  /// `<percentage>`, as the number before the `%`.
  mutating func consumePercentage() -> Double? {
    guard case .percentage(let number) = next?.tokenKind else { return nil }
    position += 1
    return number.value
  }

  /// Evaluates `value` when it is a `calc()`, consuming it on success.
  private mutating func consumeCalculationValue(peek value: CSSComponentValue)
    -> Calculation.Value?
  {
    guard case .function(let function) = value, Calculation.isCalculation(function.name),
      let calculated = Calculation.evaluate(function.value)
    else { return nil }
    position += 1
    return calculated
  }
}
