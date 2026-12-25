import Intl
import Testing

@Suite struct NumberPatternTests {
  @Test func aDecimalPatternHasNoAffixes() {
    let pattern = NumberPattern(parsing: "#,##0.###")
    #expect(pattern.positive == NumberPattern.Affixes(prefix: [], suffix: []))
    #expect(pattern.primaryGroupingSize == 3)
    #expect(pattern.secondaryGroupingSize == 3)
  }

  @Test func aPercentPatternHasItsSignAfterTheNumber() {
    let pattern = NumberPattern(parsing: "#,##0\u{A0}%")
    #expect(pattern.positive.prefix == [])
    #expect(pattern.positive.suffix == [.literal("\u{A0}"), .percentSign])
  }

  @Test func theNegativeAffixesPutAMinusSignBeforeThePositiveOnes() {
    let pattern = NumberPattern(parsing: "%#,##0")
    #expect(pattern.negative.prefix == [.minusSign, .percentSign])
    #expect(pattern.negative.suffix == [])
  }

  @Test func aPatternMayGiveItsNegativeAffixes() {
    let pattern = NumberPattern(parsing: "%\u{A0}#,#0;%\u{A0}-#,#0")
    #expect(pattern.positive.prefix == [.percentSign, .literal("\u{A0}")])
    #expect(pattern.negative.prefix == [.percentSign, .literal("\u{A0}"), .minusSign])
    #expect(pattern.primaryGroupingSize == 2)
  }

  @Test func thePlusAffixesAreTheNegativeOnesWithAPlusSign() {
    let pattern = NumberPattern(parsing: "#,##0%")
    #expect(pattern.plus == NumberPattern.Affixes(prefix: [.plusSign], suffix: [.percentSign]))
  }

  @Test func aNegativePatternWithoutAMinusSignHasAPlusSignBeforeThePositiveAffixes() {
    let pattern = NumberPattern(parsing: "¤#,##0.00;(¤#,##0.00)")
    #expect(pattern.negative.prefix == [.literal("("), .currency])
    #expect(pattern.plus == NumberPattern.Affixes(prefix: [.plusSign, .currency], suffix: []))
  }

  @Test func theCurrencySignIsAPlaceForTheCurrency() {
    let pattern = NumberPattern(parsing: "#,##0.00\u{A0}¤")
    #expect(pattern.positive.suffix == [.literal("\u{A0}"), .currency])
  }

  @Test func indianPatternsHaveASecondaryGroupingSize() {
    let pattern = NumberPattern(parsing: "#,##,##0.###")
    #expect(pattern.primaryGroupingSize == 3)
    #expect(pattern.secondaryGroupingSize == 2)
  }

  @Test func aPatternWithoutSeparatorsDoesNotGroup() {
    #expect(NumberPattern(parsing: "0.###").primaryGroupingSize == 0)
  }

  @Test func quotedTextIsLiteral() {
    let pattern = NumberPattern(parsing: "'%'#0'''")
    #expect(pattern.positive.prefix == [.literal("%")])
    #expect(pattern.positive.suffix == [.literal("'")])
  }
}
