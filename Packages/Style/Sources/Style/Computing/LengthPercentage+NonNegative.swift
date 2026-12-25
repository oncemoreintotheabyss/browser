import StyleOutput

extension LengthPercentage {
  /// The value clamped to zero, for a property whose values are never negative: a math function
  /// that makes a negative length or percentage clamps when computed (CSS Values 4, section
  /// 10.12), and only a math function can. One that mixes both is clamped once the reference
  /// length is known.
  var clampedToNonNegative: LengthPercentage {
    switch self {
    case .length(let pixels): .length(pixels: max(0, pixels))
    case .percentage(let percent): .percentage(percent: max(0, percent))
    case .calculation, .expression: self
    }
  }
}
