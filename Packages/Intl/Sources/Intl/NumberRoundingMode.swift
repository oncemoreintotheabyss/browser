/// The rounding modes of Intl.NumberFormat's and Intl.PluralRules's
/// `roundingMode` option.
///
/// ECMA-402 section 16.1, Table 15: <https://tc39.es/ecma402/#table-intl-rounding-modes>
public enum NumberRoundingMode: String, Sendable, CaseIterable {
  case ceil
  case expand
  case floor
  case halfCeil
  case halfEven
  case halfExpand
  case halfFloor
  case halfTrunc
  case trunc

  /// GetUnsignedRoundingMode ( roundingMode, sign ): the same rounding of
  /// a number's magnitude, toward zero or toward infinity.
  ///
  /// ECMA-402 section 15.5.18: <https://tc39.es/ecma402/#sec-getunsignedroundingmode>
  func unsigned(isNegative: Bool) -> UnsignedRoundingMode {
    switch self {
    case .ceil: isNegative ? .zero : .infinity
    case .expand: .infinity
    case .floor: isNegative ? .infinity : .zero
    case .halfCeil: isNegative ? .halfZero : .halfInfinity
    case .halfEven: .halfEven
    case .halfExpand: .halfInfinity
    case .halfFloor: isNegative ? .halfInfinity : .halfZero
    case .halfTrunc: .halfZero
    case .trunc: .zero
    }
  }
}

/// A rounding of a nonnegative number to one of the two candidates around
/// it, the lower (toward zero) or the upper (toward infinity).
enum UnsignedRoundingMode: Sendable {
  case halfEven
  case halfInfinity
  case halfZero
  case infinity
  case zero

  /// ApplyUnsignedRoundingMode's choice for a number between two
  /// candidates, given where it lies between them and whether the lower
  /// one is an odd multiple of the step: true for the upper.
  ///
  /// ECMA-402 section 15.5.19: <https://tc39.es/ecma402/#sec-applyunsignedroundingmode>
  func roundsUp(_ position: RoundingPosition, lowerIsOdd: Bool) -> Bool {
    switch self {
    case .halfEven: position == .aboveHalf || (position == .half && lowerIsOdd)
    case .halfInfinity: position != .belowHalf
    case .halfZero: position == .aboveHalf
    case .infinity: true
    case .zero: false
    }
  }
}

/// Where a number lies between the candidates around it.
enum RoundingPosition: Sendable {
  case aboveHalf
  case belowHalf
  case half
}
