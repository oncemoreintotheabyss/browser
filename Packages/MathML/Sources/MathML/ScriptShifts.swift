import StyleOutput

/// How far a superscript's baseline is above its base's, and a subscript's below it.
struct ScriptShifts {
  private(set) var rise = 0.0
  private(set) var drop = 0.0

  /// Zero for a script that is not there.
  init(
    base: MathBox, lower: MathBox?, upper: MathBox?, shift: MathShift, constants: MathConstants
  ) {
    if let lower {
      drop = max(
        constants[.subscriptShiftDown],
        lower.inkLineAscent - constants[.subscriptTopMax],
        constants[.subscriptBaselineDropMin] + base.inkLineDescent)
    }
    if let upper {
      rise = max(
        constants[shift == .compact ? .superscriptShiftUpCramped : .superscriptShiftUp],
        constants[.superscriptBottomMin] + upper.inkLineDescent,
        base.inkLineAscent - constants[.superscriptBaselineDropMax])
    }
    if let lower, let upper { separate(lower: lower, upper: upper, constants: constants) }
  }

  /// Leaves the font's least gap between the two scripts: first the superscript goes up, as far
  /// as its bottom may be, and then the subscript down.
  ///
  /// [MathML Core, section 3.4.1.4](https://w3c.github.io/mathml-core/#base-with-subscript-and-superscript)
  private mutating func separate(lower: MathBox, upper: MathBox, constants: MathConstants) {
    let gap = (drop - lower.inkLineAscent) + (rise - upper.inkLineDescent)
    let missing = constants[.subSuperscriptGapMin] - gap
    guard missing > 0 else { return }
    let headroom =
      constants[.superscriptBottomMaxWithSubscript] - (rise - upper.inkLineDescent)
    let raised = min(max(headroom, 0), missing)
    rise += raised
    drop += missing - raised
  }
}
