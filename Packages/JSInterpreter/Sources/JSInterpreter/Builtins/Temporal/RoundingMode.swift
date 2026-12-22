/// A Temporal rounding mode, named as the `roundingMode` option names it.
///
/// Temporal section 13.8: <https://tc39.es/proposal-temporal/#sec-temporal-getroundingmodeoption>
enum RoundingMode: String, CaseIterable {
  case ceil
  case floor
  case expand
  case trunc
  case halfCeil
  case halfFloor
  case halfExpand
  case halfTrunc
  case halfEven

  /// NegateRoundingMode: the mode that rounds a negated value the same
  /// way.
  ///
  /// Temporal section 13.9: <https://tc39.es/proposal-temporal/#sec-temporal-negateroundingmode>
  var negated: RoundingMode {
    switch self {
    case .ceil: .floor
    case .floor: .ceil
    case .halfCeil: .halfFloor
    case .halfFloor: .halfCeil
    default: self
    }
  }

  /// GetUnsignedRoundingMode's answer for a value of the given sign: how
  /// its magnitude rounds.
  ///
  /// ECMA-402 section 15.5.18: <https://tc39.es/ecma402/#sec-getunsignedroundingmode>
  func unsigned(isNegative: Bool) -> UnsignedRoundingMode {
    switch self {
    case .ceil: isNegative ? .zero : .infinity
    case .floor: isNegative ? .infinity : .zero
    case .expand: .infinity
    case .trunc: .zero
    case .halfCeil: isNegative ? .halfZero : .halfInfinity
    case .halfFloor: isNegative ? .halfInfinity : .halfZero
    case .halfExpand: .halfInfinity
    case .halfTrunc: .halfZero
    case .halfEven: .halfEven
    }
  }

  /// RoundNumberToIncrement on exact integers: `value` rounded to a
  /// multiple of `increment`.
  ///
  /// Temporal section 13.25: <https://tc39.es/proposal-temporal/#sec-temporal-roundnumbertoincrement>
  func round(_ value: Int128, toIncrement increment: Int128) -> Int128 {
    let magnitude = value.magnitude
    let quotient = Int128(magnitude / increment.magnitude)
    let remainder = Int128(magnitude % increment.magnitude)
    if remainder == 0 { return value }
    let mode = unsigned(isNegative: value < 0)
    let roundsUp = mode.roundsUp(
      lower: quotient, comparison: (remainder * 2 - increment).signum())
    let rounded = (roundsUp ? quotient + 1 : quotient) * increment
    return value < 0 ? -rounded : rounded
  }

  /// RoundNumberToIncrementAsIfPositive on exact integers: rounding as
  /// for a positive value, so that floor and trunc both go down.
  ///
  /// Temporal section 13.26: <https://tc39.es/proposal-temporal/#sec-temporal-roundnumbertoincrementasifpositive>
  func roundAsIfPositive(_ value: Int128, toIncrement increment: Int128) -> Int128 {
    var quotient = value / increment
    if value % increment < 0 { quotient -= 1 }
    let remainder = value - quotient * increment
    if remainder == 0 { return value }
    let roundsUp = unsigned(isNegative: false).roundsUp(
      lower: quotient, comparison: (remainder * 2 - increment).signum())
    return (roundsUp ? quotient + 1 : quotient) * increment
  }
}

/// How a magnitude between two integers rounds.
///
/// ECMA-402 section 15.5.19: <https://tc39.es/ecma402/#sec-applyunsignedroundingmode>
enum UnsignedRoundingMode {
  case infinity
  case zero
  case halfInfinity
  case halfZero
  case halfEven

  /// Whether a magnitude strictly between `lower` and `lower + 1` rounds
  /// up; `comparison` is the sign of its distance past the midpoint.
  func roundsUp(lower: Int128, comparison: Int128) -> Bool {
    switch self {
    case .infinity: return true
    case .zero: return false
    default: break
    }
    if comparison != 0 { return comparison > 0 }
    switch self {
    case .halfInfinity: return true
    case .halfEven: return lower % 2 != 0
    default: return false
    }
  }
}
