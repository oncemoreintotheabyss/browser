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
      guard case .function(let function) = value,
        let calculated = Calculation.length(function, allowsPercentage: allowsPercentage)
      else { return nil }
      position += 1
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
    guard let calculated = consumeCalculatedNumber(peek: value) else { return nil }
    return range.allowsNegative ? calculated : max(calculated, 0)
  }

  /// `<integer>`: a number token with the integer flag, or a math function
  /// of type `<number>` rounded to the nearest integer (section 10.9), and
  /// clamped to what an `Int32` holds.
  mutating func consumeInteger() -> Int? {
    guard let value = next else { return nil }
    if case .number(let number) = value.tokenKind {
      guard number.isInteger, let integer = Int(exactly: number.value) else { return nil }
      position += 1
      return integer
    }
    guard let calculated = consumeCalculatedNumber(peek: value) else { return nil }
    let limit = Double(Int32.max)
    return Int(min(max(calculated.rounded(), -limit), limit))
  }

  /// `<angle>` in degrees, or a math function of that type (CSS Values 4,
  /// section 7.1).
  mutating func consumeAngle() -> Double? {
    guard let value = next else { return nil }
    let degrees: Double?
    switch value {
    case .token(let token):
      guard case .dimension(let number, let unit) = token.kind,
        let (type, factor) = DimensionUnit.canonical(unit), type == .angle
      else { return nil }
      degrees = number.value * factor
    case .function(let function):
      degrees = Calculation.angle(function)
    case .block:
      degrees = nil
    }
    guard let degrees else { return nil }
    position += 1
    return degrees
  }

  /// `<time>` in seconds, or a math function of that type (CSS Values 4,
  /// section 7.2). A negative time written as a dimension is rejected
  /// unless `range` allows it; a math function is always taken, to be
  /// clamped when computed.
  mutating func consumeTime(range: NumericRange = .all) -> Double? {
    guard let value = next else { return nil }
    let seconds: Double?
    switch value {
    case .token(let token):
      guard case .dimension(let number, let unit) = token.kind,
        let (type, factor) = DimensionUnit.canonical(unit), type == .time,
        range.allowsNegative || number.value >= 0
      else { return nil }
      seconds = number.value * factor
    case .function(let function):
      seconds = Calculation.time(function)
    case .block:
      seconds = nil
    }
    guard let seconds else { return nil }
    position += 1
    return seconds
  }

  /// `<percentage>`, as the number before the `%`.
  mutating func consumePercentage() -> Double? {
    if case .percentage(let number) = next?.tokenKind {
      position += 1
      return number.value
    }
    guard case .function(let function) = next,
      case .percentage(let percent) = Calculation.component(function)
    else { return nil }
    position += 1
    return percent
  }

  /// `<number> | <percentage>`, a percentage as the number it is a
  /// hundredth of. A math function's percentages stand for those numbers
  /// too, so `progress(1%, 0%, 100%)` and `calc(10% / 20%)` are numbers.
  mutating func consumeNumberOrPercentage() -> Double? {
    switch next?.tokenKind {
    case .number(let number):
      position += 1
      return number.value
    case .percentage(let number):
      position += 1
      return number.value / 100
    default:
      break
    }
    guard case .function(let function) = next else { return nil }
    let value: Double
    switch Calculation.component(function) {
    case .number(let number): value = number
    case .percentage(let percent): value = percent / 100
    default: return nil
    }
    position += 1
    return value
  }

  /// Evaluates `value` when it is a math function of type `<number>`,
  /// consuming it on success.
  private mutating func consumeCalculatedNumber(peek value: CSSComponentValue) -> Double? {
    guard case .function(let function) = value, let calculated = Calculation.number(function)
    else { return nil }
    position += 1
    return calculated
  }
}
