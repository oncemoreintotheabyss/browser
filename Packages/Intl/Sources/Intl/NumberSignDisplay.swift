/// When a formatted number shows its sign: Intl.NumberFormat's
/// `signDisplay` option.
public enum NumberSignDisplay: String, Hashable, Sendable, CaseIterable {
  case always
  case auto
  case exceptZero
  case negative
  case never

  /// The sign a value is written with, after rounding: GetNumberFormatPattern's
  /// choice among the zero, positive, and negative patterns.
  ///
  /// ECMA-402 section 16.5.11: <https://tc39.es/ecma402/#sec-getnumberformatpattern>
  func sign(of value: IntlMathematicalValue) -> WrittenSign {
    let (isNegative, isZero) =
      switch value {
      case .finite(let decimal): (decimal.isNegative, decimal.isZero)
      case .infinity(let isNegative): (isNegative, false)
      case .nan: (false, false)
      }
    let isNaN = value == .nan
    switch self {
    case .never: return .none
    case .auto: return isNegative ? .minus : .none
    case .always: return isNegative ? .minus : .plus
    case .exceptZero:
      if isNaN || isZero { return .none }
      return isNegative ? .minus : .plus
    case .negative: return isNegative && !isZero ? .minus : .none
    }
  }
}

/// The sign a number is written with.
enum WrittenSign {
  case minus
  case none
  case plus
}
