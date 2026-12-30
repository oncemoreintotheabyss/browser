/// A layout constant of the OpenType `MATH` table's `MathConstants`, one of its value records.
/// Each raw value is the record's place in the table.
///
/// [MathML Core, section 5.1](https://w3c.github.io/mathml-core/#layout-constants-mathconstants)
enum MathConstant: Int, CaseIterable {
  case axisHeight = 1
  case subscriptShiftDown = 4
  case subscriptTopMax = 5
  case subscriptBaselineDropMin = 6
  case superscriptShiftUp = 7
  case superscriptShiftUpCramped = 8
  case superscriptBottomMin = 9
  case superscriptBaselineDropMax = 10
  case subSuperscriptGapMin = 11
  case superscriptBottomMaxWithSubscript = 12
  case spaceAfterScript = 13
  case stackTopShiftUp = 18
  case stackTopDisplayStyleShiftUp = 19
  case stackBottomShiftDown = 20
  case stackBottomDisplayStyleShiftDown = 21
  case stackGapMin = 22
  case stackDisplayStyleGapMin = 23
  case fractionNumeratorShiftUp = 28
  case fractionNumeratorDisplayStyleShiftUp = 29
  case fractionDenominatorShiftDown = 30
  case fractionDenominatorDisplayStyleShiftDown = 31
  case fractionNumeratorGapMin = 32
  case fractionNumeratorDisplayStyleGapMin = 33
  case fractionRuleThickness = 34
  case fractionDenominatorGapMin = 35
  case fractionDenominatorDisplayStyleGapMin = 36
}
