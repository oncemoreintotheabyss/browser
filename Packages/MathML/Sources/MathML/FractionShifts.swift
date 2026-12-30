import StyleOutput

/// How far a numerator's baseline is above a fraction's, and a denominator's below it.
struct FractionShifts {
  private(set) var rise: Double
  private(set) var drop: Double

  /// [MathML Core, section 3.3.2.1](https://w3c.github.io/mathml-core/#fraction-with-nonzero-line-thickness)
  init(
    aroundBar thickness: Double, numerator: MathBox, denominator: MathBox, style: MathStyle,
    constants: MathConstants
  ) {
    let isCompact = style == .compact
    let axis = constants[.axisHeight]
    let gapAbove =
      constants[isCompact ? .fractionNumeratorGapMin : .fractionNumeratorDisplayStyleGapMin]
    let gapBelow =
      constants[isCompact ? .fractionDenominatorGapMin : .fractionDenominatorDisplayStyleGapMin]
    rise = max(
      constants[isCompact ? .fractionNumeratorShiftUp : .fractionNumeratorDisplayStyleShiftUp],
      axis + thickness / 2 + gapAbove + numerator.inkLineDescent)
    drop = max(
      constants[
        isCompact ? .fractionDenominatorShiftDown : .fractionDenominatorDisplayStyleShiftDown],
      thickness / 2 + gapBelow + denominator.inkLineAscent - axis)
  }

  /// A fraction with no bar.
  ///
  /// [MathML Core, section 3.3.2.2](https://w3c.github.io/mathml-core/#fraction-with-zero-line-thickness)
  init(
    stacking top: MathBox, over bottom: MathBox, style: MathStyle, constants: MathConstants
  ) {
    let isCompact = style == .compact
    rise = constants[isCompact ? .stackTopShiftUp : .stackTopDisplayStyleShiftUp]
    drop = constants[isCompact ? .stackBottomShiftDown : .stackBottomDisplayStyleShiftDown]
    let gap = (drop - bottom.inkLineAscent) + (rise - top.inkLineDescent)
    let missing = constants[isCompact ? .stackGapMin : .stackDisplayStyleGapMin] - gap
    guard missing > 0 else { return }
    rise += missing / 2
    drop += missing / 2
  }
}
