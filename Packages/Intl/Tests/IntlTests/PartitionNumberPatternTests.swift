import Intl
import Testing

@Suite struct PartitionNumberPatternTests {
  static let digits = NumberDigitOptions(roundingType: .fractionDigits)

  func options(
    locale: String = "en", numberingSystem: String = "latn", style: NumberStyle = .decimal,
    signDisplay: NumberSignDisplay = .auto, grouping: NumberGrouping = .auto
  ) -> NumberFormatOptions {
    NumberFormatOptions(
      locale: locale, numberingSystem: numberingSystem, style: style, signDisplay: signDisplay,
      grouping: grouping, digitOptions: Self.digits)
  }

  func number(_ text: String) -> IntlMathematicalValue {
    .finite(DecimalValue(parsing: text)!)
  }

  func written(_ value: IntlMathematicalValue, _ options: NumberFormatOptions) -> String {
    partitionNumberPattern(value, options).map(\.value).joined()
  }

  @Test func aDecimalIsSplitIntoGroupsAndAFraction() {
    let parts = partitionNumberPattern(number("1234.5"), options())
    #expect(
      parts == [
        NumberFormatPart(type: .integer, value: "1"), NumberFormatPart(type: .group, value: ","),
        NumberFormatPart(type: .integer, value: "234"),
        NumberFormatPart(type: .decimal, value: "."),
        NumberFormatPart(type: .fraction, value: "5"),
      ])
  }

  @Test func aNegativeNumberHasAMinusSign() {
    let parts = partitionNumberPattern(number("-7"), options())
    #expect(
      parts == [
        NumberFormatPart(type: .minusSign, value: "-"),
        NumberFormatPart(type: .integer, value: "7"),
      ])
  }

  @Test func theLocaleGivesTheSymbols() {
    #expect(written(number("1234.5"), options(locale: "de")) == "1.234,5")
  }

  @Test func theNumberingSystemGivesTheDigits() {
    #expect(written(number("1234.5"), options(locale: "ar", numberingSystem: "arab")) == "١٬٢٣٤٫٥")
  }

  @Test func aPercentIsAHundredTimesTheNumber() {
    let parts = partitionNumberPattern(number("0.256"), options(locale: "de", style: .percent))
    #expect(
      parts == [
        NumberFormatPart(type: .integer, value: "25"), NumberFormatPart(type: .decimal, value: ","),
        NumberFormatPart(type: .fraction, value: "6"),
        NumberFormatPart(type: .literal, value: "\u{A0}"),
        NumberFormatPart(type: .percentSign, value: "%"),
      ])
  }

  @Test func notANumberAndInfinityAreTheLocalesWords() {
    #expect(partitionNumberPattern(.nan, options()) == [NumberFormatPart(type: .nan, value: "NaN")])
    #expect(written(.infinity(isNegative: true), options()) == "-∞")
    #expect(written(.infinity(isNegative: false), options(signDisplay: .always)) == "+∞")
  }

  @Test(arguments: [
    (NumberSignDisplay.auto, "-0", "-0"), (.auto, "0", "0"), (.always, "0", "+0"),
    (.always, "-0", "-0"), (.exceptZero, "-0", "0"), (.exceptZero, "5", "+5"),
    (.negative, "-0", "0"), (.negative, "-5", "-5"), (.never, "-5", "5"),
  ])
  func signDisplayChoosesTheSign(signDisplay: NumberSignDisplay, value: String, expected: String) {
    #expect(written(number(value), options(signDisplay: signDisplay)) == expected)
  }

  @Test func theSignFollowsTheRoundedNumber() {
    #expect(written(number("-0.0001"), options(signDisplay: .exceptZero)) == "0")
    #expect(written(number("-0.0001"), options(signDisplay: .negative)) == "0")
  }

  @Test func groupingCanBeTurnedOff() {
    #expect(written(number("1234567"), options(grouping: .never)) == "1234567")
  }
}
