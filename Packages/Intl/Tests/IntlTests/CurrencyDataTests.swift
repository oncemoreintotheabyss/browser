import Intl
import Testing

@Suite struct CurrencyDataTests {
  @Test(arguments: [("JPY", 0), ("USD", 2), ("KWD", 3), ("XAU", 2), ("QQQ", 2)])
  func currencyDigitsAreISO4217sMinorUnits(currency: String, digits: Int) {
    #expect(currencyDigits(currency) == digits)
  }

  @Test func aLocaleHasItsCurrencyPatterns() {
    let format = LocaleCurrencyFormat.of(locale: "en", numberingSystem: "latn")
    #expect(format.standardPattern == "¤#,##0.00")
    #expect(format.accountingPattern == "¤#,##0.00;(¤#,##0.00)")
    #expect(format.insertBetween == "\u{A0}")
  }

  @Test func currencyPatternsFallBackToTheLanguageAndTheRoot() {
    let swiss = LocaleCurrencyFormat.of(locale: "de-CH", numberingSystem: "latn")
    #expect(swiss.standardPattern == "¤\u{A0}#,##0.00;¤-#,##0.00")
    let german = LocaleCurrencyFormat.of(locale: "de-DE", numberingSystem: "arab")
    #expect(german.standardPattern == "#,##0.00\u{A0}¤")
    let root = LocaleCurrencyFormat.of(locale: "xx", numberingSystem: "latn")
    #expect(root.standardPattern == "¤\u{A0}#,##0.00")
  }

  @Test func aLocaleHasItsUnitPatterns() {
    let english = LocaleCurrencyFormat.of(locale: "en", numberingSystem: "latn")
    #expect(english.unitPattern("one") == "{0} {1}")
    let japanese = LocaleCurrencyFormat.of(locale: "ja", numberingSystem: "latn")
    #expect(japanese.unitPattern("other") == "{0}{1}")
  }

  @Test(arguments: [
    ("en", "USD", "$"), ("en-GB", "USD", "US$"), ("de", "USD", "$"), ("en", "QQQ", "QQQ"),
    ("ja", "JPY", "￥"),
  ])
  func aCurrencyHasASymbolInALocale(locale: String, currency: String, symbol: String) {
    #expect(CurrencyNames.symbol(of: currency, locale: locale) == symbol)
  }

  @Test func theNarrowSymbolFallsBackToTheSymbol() {
    #expect(CurrencyNames.narrowSymbol(of: "TWD", locale: "zh") == "NT$")
    #expect(CurrencyNames.narrowSymbol(of: "QQQ", locale: "en") == "QQQ")
  }

  @Test func aCurrencyHasANameForEachPluralCategory() {
    #expect(CurrencyNames.name(of: "USD", locale: "en") == "US Dollar")
    #expect(CurrencyNames.pluralName(of: "USD", locale: "en", category: "one") == "US dollar")
    #expect(CurrencyNames.pluralName(of: "USD", locale: "en", category: "other") == "US dollars")
    #expect(CurrencyNames.pluralName(of: "USD", locale: "en", category: "few") == "US dollars")
    #expect(CurrencyNames.pluralName(of: "QQQ", locale: "en", category: "one") == "QQQ")
  }
}
