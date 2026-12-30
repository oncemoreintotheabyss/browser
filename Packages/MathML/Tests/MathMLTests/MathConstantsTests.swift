import CoreText
import Testing

@testable import MathML

@Suite struct MathConstantsTests {
  @Test func aMathFontsConstantsAreItsTables() {
    let constants = MathConstants(font: Fonts.math)

    #expect(constants[.axisHeight] == 258)
    #expect(constants[.superscriptShiftUp] == 360)
    #expect(constants[.superscriptShiftUpCramped] == 252)
    #expect(constants[.fractionNumeratorDisplayStyleShiftUp] == 640)
    #expect(constants[.fractionDenominatorDisplayStyleGapMin] == 150)
    #expect(constants.fractionRuleThickness == 68)
  }

  @Test func constantsAreInPixelsAtTheFontsSize() {
    let font = CTFontCreateCopyWithAttributes(Fonts.math, 20, nil, nil)

    #expect(abs(MathConstants(font: font)[.axisHeight] - 5.16) < 0.0001)
  }

  /// Times New Roman's x-height is 916 units and its underline 100 thick.
  @Test func aFontWithoutAMathTableHasTheFallbacks() {
    let constants = MathConstants(font: Fonts.text)

    #expect(constants[.axisHeight] == 458)
    #expect(constants[.superscriptBottomMin] == 229)
    #expect(constants[.spaceAfterScript] == 2048.0 / 24)
    #expect(constants.fractionRuleThickness == 100)
    #expect(constants[.stackDisplayStyleGapMin] == 700)
    #expect(constants[.fractionNumeratorShiftUp] == 0)
    #expect(constants[.superscriptShiftUp] > 0)
  }
}
