import StyleOutput

/// The math content of an `msub`, `msup`, or `msubsup` element: a base with a subscript, a
/// superscript, or both after it.
///
/// `math-shift: compact`, as in a denominator or under a root, raises a superscript by the font's
/// smaller, cramped shift.
///
/// [MathML Core, section 3.4.1](https://w3c.github.io/mathml-core/#subscripts-and-superscripts-msub-msup-msubsup)
public struct ScriptLayout: Sendable, Equatable {
  /// The math content's box. The base is at its start, on its baseline.
  public let content: MathBox
  public let `subscript`: MathPlacement?
  public let superscript: MathPlacement?

  public init(
    base: MathBox, subscript lower: MathBox?, superscript upper: MathBox?, shift: MathShift,
    constants: MathConstants
  ) {
    // A large operator's subscript is tucked under its slant. The size of anything else leaves
    // its slant out, so its superscript has to clear it.
    let lowerOffset = base.inlineSize - (base.isLargeOperator ? base.italicCorrection : 0)
    let upperOffset = base.inlineSize + (base.isLargeOperator ? 0 : base.italicCorrection)
    let shifts = ScriptShifts(
      base: base, lower: lower, upper: upper, shift: shift, constants: constants)

    var children = [(box: base, placement: MathPlacement(inlineOffset: 0, baselineRise: 0))]
    if let lower {
      let placement = MathPlacement(inlineOffset: lowerOffset, baselineRise: -shifts.drop)
      children.append((lower, placement))
      `subscript` = placement
    } else {
      `subscript` = nil
    }
    if let upper {
      let placement = MathPlacement(inlineOffset: upperOffset, baselineRise: shifts.rise)
      children.append((upper, placement))
      superscript = placement
    } else {
      superscript = nil
    }

    let scripts = children.dropFirst()
    let scriptsEnd = scripts.map { $0.placement.inlineOffset + $0.box.inlineSize }.max()
    content = MathBox(
      around: children,
      inlineSize: scriptsEnd.map { $0 + constants[.spaceAfterScript] } ?? base.inlineSize)
  }
}
