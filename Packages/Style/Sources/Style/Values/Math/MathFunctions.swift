import Foundation

/// The math functions on plain numbers, with the argument ranges CSS
/// Values 4 gives for each (sections 10.3.1, 10.4.1, and 10.5.1). NaN is
/// infectious in every function, unlike in some of JavaScript's.
enum MathFunctions {
  /// `round()`, section 10.3.
  static func round(
    _ strategy: CalculationNode.RoundingStrategy, _ value: Double, _ step: Double
  ) -> Double {
    if value.isNaN || step.isNaN || step == 0 { return .nan }
    if value.isInfinite { return step.isInfinite ? .nan : value }
    if step.isInfinite { return roundByInfinity(strategy, value) }
    let size = Swift.abs(step)
    if value.truncatingRemainder(dividingBy: size) == 0 { return value }
    var lower = (value / size).rounded(.down) * size
    var upper = lower + size
    // "If lower B would be zero, it is specifically equal to 0⁺; if upper
    // B would be zero, it is specifically equal to 0⁻."
    if lower == 0 { lower = 0 }
    if upper == 0 { upper = -0.0 }
    switch strategy {
    case .downward: return lower
    case .upward: return upper
    case .toZero: return Swift.abs(lower) < Swift.abs(upper) ? lower : upper
    case .nearest: return Swift.abs(value - lower) < Swift.abs(upper - value) ? lower : upper
    }
  }

  /// A finite value rounded to an infinite step.
  private static func roundByInfinity(
    _ strategy: CalculationNode.RoundingStrategy, _ value: Double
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

  /// `mod()` and `rem()`, section 10.3: the value shifted by a multiple of
  /// the step to between zero and the step (`mod()`), or to between zero
  /// and the step on the value's side of zero (`rem()`).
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

  /// `progress()`, CSS Values 5: (value - start) / (end - start), clamped
  /// to [0, 1] unless `isClamped` is false. When start and end are equal
  /// it is 0 if clamped, and otherwise 0, -∞, or +∞ as the value is equal
  /// to, less than, or greater than them.
  static func progress(value: Double, start: Double, end: Double, isClamped: Bool) -> Double {
    if value.isNaN || start.isNaN || end.isNaN { return .nan }
    guard start != end else {
      if isClamped || value == start { return 0 }
      return value < start ? -.infinity : .infinity
    }
    let progress = (value - start) / (end - start)
    guard isClamped else { return progress }
    return min(max(progress, 0), 1)
  }

  /// `hypot()`, section 10.5.
  static func hypot(_ values: [Double]) -> Double {
    if values.contains(where: \.isNaN) { return .nan }
    if values.contains(where: \.isInfinite) { return .infinity }
    return values.map { $0 * $0 }.reduce(0, +).squareRoot()
  }

  /// The functions of one number. The trigonometric ones take radians.
  static func unary(_ function: CalculationNode.UnaryFunction, _ value: Double) -> Double {
    if value.isNaN { return .nan }
    switch function {
    case .abs: return value.sign == .plus ? value : -value
    case .acos: return Foundation.acos(value)
    case .asin: return Foundation.asin(value)
    case .atan: return Foundation.atan(value)
    case .cos: return Foundation.cos(value)
    case .exp: return Foundation.exp(value)
    case .sign: return value > 0 ? 1 : value < 0 ? -1 : value
    case .sin: return Foundation.sin(value)
    case .sqrt: return value.squareRoot()
    case .tan: return Foundation.tan(value)
    }
  }

  /// The functions of two numbers.
  static func binary(_ function: CalculationNode.BinaryFunction, _ first: Double, _ second: Double)
    -> Double
  {
    if first.isNaN || second.isNaN { return .nan }
    switch function {
    case .atan2: return Foundation.atan2(first, second)
    case .log: return logarithm(first, base: second)
    case .pow: return power(first, second)
    }
  }

  /// `pow()`: C's `pow`, except that 1 and -1 to an infinite power are NaN
  /// (the table of section 10.5.1, which follows JavaScript).
  private static func power(_ base: Double, _ exponent: Double) -> Double {
    if exponent.isInfinite, Swift.abs(base) == 1 { return .nan }
    return Foundation.pow(base, exponent)
  }

  /// `log(A, B)`, section 10.5.1.
  private static func logarithm(_ value: Double, base: Double) -> Double {
    if base == 1 || base < 0 || value < 0 { return .nan }
    if value == 0 { return -.infinity }
    if value == 1 { return 0 }
    if value == .infinity { return .infinity }
    return Foundation.log(value) / Foundation.log(base)
  }
}
