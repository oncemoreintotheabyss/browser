import Intl
import Testing

@Suite struct CurrencyPartitionTests {
  func options(
    locale: String = "en", currency: String = "USD", display: CurrencyDisplay = .symbol,
    sign: CurrencySign = .standard, signDisplay: NumberSignDisplay = .auto
  ) -> NumberFormatOptions {
    let digits = currencyDigits(currency)
    let currencyOptions = CurrencyFormatOptions(code: currency, display: display, sign: sign)
    return NumberFormatOptions(
      locale: locale, numberingSystem: "latn", style: .currency(currencyOptions),
      signDisplay: signDisplay, grouping: .auto,
      digitOptions: NumberDigitOptions(
        minimumFractionDigits: digits, maximumFractionDigits: digits,
        roundingType: .fractionDigits))
  }

  func number(_ text: String) -> IntlMathematicalValue {
    .finite(DecimalValue(parsing: text)!)
  }

  func written(_ text: String, _ options: NumberFormatOptions) -> String {
    partitionNumberPattern(number(text), options).map(\.value).joined()
  }

  @Test func theSymbolTakesThePlaceOfTheCurrencySign() {
    let parts = partitionNumberPattern(number("1234.5"), options())
    #expect(
      parts == [
        NumberFormatPart(type: .currency, value: "$"),
        NumberFormatPart(type: .integer, value: "1"), NumberFormatPart(type: .group, value: ","),
        NumberFormatPart(type: .integer, value: "234"),
        NumberFormatPart(type: .decimal, value: "."),
        NumberFormatPart(type: .fraction, value: "50"),
      ])
  }

  @Test func theLocaleGivesThePatternAndTheSymbol() {
    #expect(written("-987", options(locale: "de")) == "-987,00\u{A0}$")
    #expect(written("987", options(locale: "en-GB")) == "US$987.00")
    #expect(written("987", options(locale: "ja", currency: "JPY")) == "￥987")
  }

  @Test func aCodeIsSpacedFromTheDigits() {
    let parts = partitionNumberPattern(number("-1"), options(display: .code))
    #expect(
      parts == [
        NumberFormatPart(type: .minusSign, value: "-"),
        NumberFormatPart(type: .currency, value: "USD"),
        NumberFormatPart(type: .literal, value: "\u{A0}"),
        NumberFormatPart(type: .integer, value: "1"),
        NumberFormatPart(type: .decimal, value: "."),
        NumberFormatPart(type: .fraction, value: "00"),
      ])
  }

  @Test func aSymbolThatIsNotALetterIsNotSpaced() {
    #expect(written("1", options(locale: "en", currency: "EUR")) == "€1.00")
  }

  @Test func theNarrowSymbolIsShorter() {
    #expect(written("1", options(locale: "en-GB", display: .narrowSymbol)) == "$1.00")
  }

  @Test(arguments: [
    (NumberSignDisplay.auto, "-987", "($987.00)"), (.auto, "-0", "($0.00)"),
    (.always, "987", "+$987.00"), (.always, "0", "+$0.00"), (.exceptZero, "-0.0001", "$0.00"),
    (.never, "-987", "$987.00"),
  ])
  func theAccountingPatternPutsNegativeAmountsInParentheses(
    signDisplay: NumberSignDisplay, value: String, expected: String
  ) {
    #expect(written(value, options(sign: .accounting, signDisplay: signDisplay)) == expected)
  }

  @Test func theNameGoesBesideTheNumberInItsPluralForm() {
    #expect(written("1", options(display: .name)) == "1.00 US dollars")
    #expect(written("-1234", options(display: .name)) == "-1,234.00 US dollars")
    let oneYen = options(currency: "JPY", display: .name)
    #expect(written("1", oneYen) == "1 Japanese yen")
  }

  @Test func theNameIsAPartOfItsOwn() {
    let parts = partitionNumberPattern(number("2"), options(currency: "JPY", display: .name))
    #expect(
      parts == [
        NumberFormatPart(type: .integer, value: "2"),
        NumberFormatPart(type: .literal, value: " "),
        NumberFormatPart(type: .currency, value: "Japanese yen"),
      ])
  }
}
