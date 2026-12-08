/// The arithmetic of `CalculationExpression`'s functions, with the argument
/// ranges and IEEE-754 semantics CSS Values 4 gives (sections 10.2, 10.3,
/// 10.5, and 10.9.2). The same rules as Style's own evaluator.
enum CalculationArithmetic {
  /// The smaller value, with NaN infectious and 0⁻ less than 0⁺.
  static func lesser(_ first: Double, _ second: Double) -> Double {
    if first.isNaN || second.isNaN { return .nan }
    if first == second { return first.sign == .minus ? first : second }
    return first < second ? first : second
  }

  /// The larger value, with NaN infectious and 0⁺ greater than 0⁻.
  static func greater(_ first: Double, _ second: Double) -> Double {
    if first.isNaN || second.isNaN { return .nan }
    if first == second { return first.sign == .plus ? first : second }
    return first > second ? first : second
  }

  /// `clamp(MIN, VAL, MAX)` is `max(MIN, min(VAL, MAX))`; a nil bound is
  /// `none`.
  static func clamp(minimum: Double?, value: Double, maximum: Double?) -> Double {
    var result = value
    if let maximum { result = lesser(result, maximum) }
    if let minimum { result = greater(minimum, result) }
    return result
  }

  /// `round()`, section 10.3.
  static func round(
    _ strategy: CalculationExpression.RoundingStrategy, _ value: Double, _ step: Double
  ) -> Double {
    if value.isNaN || step.isNaN || step == 0 { return .nan }
    if value.isInfinite { return step.isInfinite ? .nan : value }
    if step.isInfinite { return roundByInfinity(strategy, value) }
    let size = abs(step)
    if value.truncatingRemainder(dividingBy: size) == 0 { return value }
    var lower = (value / size).rounded(.down) * size
    var upper = lower + size
    if lower == 0 { lower = 0 }
    if upper == 0 { upper = -0.0 }
    switch strategy {
    case .downward: return lower
    case .upward: return upper
    case .toZero: return abs(lower) < abs(upper) ? lower : upper
    case .nearest: return abs(value - lower) < abs(upper - value) ? lower : upper
    }
  }

  private static func roundByInfinity(
    _ strategy: CalculationExpression.RoundingStrategy, _ value: Double
  ) -> Double {
    switch strategy {
    case .nearest, .toZero:
      return value.sign == .plus ? 0 : -0.0
    case .upward:
      if value > 0 { return .infinity }
      return value.sign == .plus ? 0 : -0.0
    case .downward:
      if value < 0 { return -.infinity }
      return value.sign == .minus ? -0.0 : 0
    }
  }

  /// `mod()` and `rem()`, section 10.3.
  static func modulus(_ value: Double, _ step: Double, isModulo: Bool) -> Double {
    if value.isNaN || step.isNaN || step == 0 || value.isInfinite { return .nan }
    if step.isInfinite {
      if isModulo, value.sign != step.sign { return .nan }
      return value
    }
    let remainder = value.truncatingRemainder(dividingBy: step)
    guard isModulo else { return remainder }
    if remainder == 0 { return step.sign == .minus ? -0.0 : 0 }
    return (remainder < 0) != (step < 0) ? remainder + step : remainder
  }

  /// `hypot()`, section 10.5.
  static func hypot(_ values: [Double]) -> Double {
    if values.contains(where: \.isNaN) { return .nan }
    if values.contains(where: \.isInfinite) { return .infinity }
    return values.map { $0 * $0 }.reduce(0, +).squareRoot()
  }
}
