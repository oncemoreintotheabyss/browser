import Intl
import Testing

@Suite struct NumberRangeTests {
  func options(
    locale: String = "en-US", style: NumberStyle = .decimal,
    signDisplay: NumberSignDisplay = .auto, fractionDigits: ClosedRange<Int> = 0...3
  ) -> NumberFormatOptions {
    NumberFormatOptions(
      locale: locale, numberingSystem: "latn", style: style, signDisplay: signDisplay,
      grouping: .auto,
      digitOptions: NumberDigitOptions(
        minimumFractionDigits: fractionDigits.lowerBound,
        maximumFractionDigits: fractionDigits.upperBound, roundingType: .fractionDigits))
  }

  func currency(_ code: String) -> NumberStyle {
    .currency(CurrencyFormatOptions(code: code, display: .symbol, sign: .standard))
  }

  func number(_ text: String) -> IntlMathematicalValue {
    .finite(DecimalValue(parsing: text)!)
  }

  func written(_ start: String, _ end: String, _ options: NumberFormatOptions) -> String? {
    partitionNumberRangePattern(number(start), number(end), options)?.map(\.value).joined()
  }

  @Test func notANumberHasNoRange() {
    #expect(partitionNumberRangePattern(.nan, number("1"), options()) == nil)
    #expect(partitionNumberRangePattern(number("1"), .nan, options()) == nil)
  }

  @Test func plainNumbersAreJoinedByTheLocalesPattern() {
    let big = options()
    #expect(
      written("987654321987654321", "987654321987654322", big)
        == "987,654,321,987,654,321–987,654,321,987,654,322")
    #expect(written("5", "3", big) == "5–3")
    #expect(written("1", "2", options(locale: "pt-PT")) == "1 - 2")
  }

  @Test func aOneCharacterAffixIsRepeatedWithSpaces() {
    let dollars = options(style: currency("USD"), fractionDigits: 0...0)
    #expect(written("3", "5", dollars) == "$3 – $5")
    let parts = partitionNumberRangePattern(number("3"), number("5"), dollars)
    #expect(
      parts == [
        NumberRangePart(type: .currency, value: "$", source: .startRange),
        NumberRangePart(type: .integer, value: "3", source: .startRange),
        NumberRangePart(type: .literal, value: " – ", source: .shared),
        NumberRangePart(type: .currency, value: "$", source: .endRange),
        NumberRangePart(type: .integer, value: "5", source: .endRange),
      ])
  }

  @Test func aLongerAffixIsShared() {
    let signed = options(style: currency("USD"), signDisplay: .always, fractionDigits: 2...2)
    #expect(written("2.9", "3.1", signed) == "+$2.90–3.10")
    let euros = options(locale: "pt-PT", style: currency("EUR"), fractionDigits: 0...0)
    #expect(written("3", "5", euros) == "3 - 5\u{A0}€")
    let signedEuros = options(
      locale: "pt-PT", style: currency("EUR"), signDisplay: .always, fractionDigits: 2...2)
    #expect(written("2.9", "3.1", signedEuros) == "+2,90 - 3,10\u{A0}€")
  }

  @Test func differentAffixesAreRepeated() {
    let dollars = options(style: currency("USD"), signDisplay: .always, fractionDigits: 0...0)
    #expect(written("-3", "5", dollars) == "-$3 – +$5")
  }

  @Test func aUnitIsShared() {
    let meters = options(style: .unit(UnitFormatOptions(unit: "meter", display: .short)))
    #expect(written("3", "5", meters) == "3–5 m")
  }

  @Test func numbersWrittenTheSameAreApproximate() {
    let dollars = options(style: currency("USD"), fractionDigits: 0...0)
    #expect(written("2.9", "3.1", dollars) == "~$3")
    #expect(written("-2.9", "-3.1", dollars) == "~-$3")
    let parts = partitionNumberRangePattern(number("1"), number("1"), dollars)
    #expect(
      parts == [
        NumberRangePart(type: .approximatelySign, value: "~", source: .shared),
        NumberRangePart(type: .currency, value: "$", source: .shared),
        NumberRangePart(type: .integer, value: "1", source: .shared),
      ])
    let euros = options(locale: "pt-PT", style: currency("EUR"), fractionDigits: 0...0)
    #expect(written("2.9", "3.1", euros) == "~3\u{A0}€")
  }
}
