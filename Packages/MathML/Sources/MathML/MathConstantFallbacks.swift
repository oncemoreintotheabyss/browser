import CoreText

/// What MathML Core uses for the constants a font does not give, from its other tables, in font
/// design units.
///
/// [MathML Core, section 5.1](https://w3c.github.io/mathml-core/#layout-constants-mathconstants)
struct MathConstantFallbacks {
  private let xHeight: Double
  private let subscriptOffset: Double
  private let superscriptOffset: Double
  private let ruleThickness: Double
  private let unitsPerEm: Double

  init(font: CTFont) {
    let metrics = FontTable("OS/2", of: font)
    let postScript = FontTable("post", of: font)
    let units = { (value: Int?) in Double(value ?? 0) }
    xHeight = units(metrics?.signed(at: 86))
    subscriptOffset = units(metrics?.signed(at: 16))
    superscriptOffset = units(metrics?.signed(at: 24))
    ruleThickness = units(postScript?.signed(at: 10))
    unitsPerEm = Double(CTFontGetUnitsPerEm(font))
  }

  subscript(_ constant: MathConstant) -> Double {
    switch constant {
    case .axisHeight: xHeight / 2
    case .spaceAfterScript: unitsPerEm / 24
    case .stackDisplayStyleGapMin: 7 * ruleThickness
    case .stackGapMin: 3 * ruleThickness
    case .subscriptShiftDown: subscriptOffset
    case .subscriptTopMax, .superscriptBottomMaxWithSubscript: xHeight * 4 / 5
    case .subSuperscriptGapMin: 4 * ruleThickness
    case .superscriptBottomMin: xHeight / 4
    case .superscriptShiftUp: superscriptOffset
    case .fractionDenominatorDisplayStyleGapMin, .fractionNumeratorDisplayStyleGapMin:
      3 * ruleThickness
    case .fractionDenominatorGapMin, .fractionNumeratorGapMin, .fractionRuleThickness:
      ruleThickness
    case .fractionDenominatorDisplayStyleShiftDown, .fractionDenominatorShiftDown,
      .fractionNumeratorDisplayStyleShiftUp, .fractionNumeratorShiftUp,
      .stackBottomDisplayStyleShiftDown, .stackBottomShiftDown, .stackTopDisplayStyleShiftUp,
      .stackTopShiftUp, .subscriptBaselineDropMin, .superscriptBaselineDropMax,
      .superscriptShiftUpCramped:
      0
    }
  }
}
