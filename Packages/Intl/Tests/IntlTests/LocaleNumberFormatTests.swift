import Intl
import Testing

@Suite struct LocaleNumberFormatTests {
  @Test func englishUsesTheRootData() {
    let format = LocaleNumberFormat.of(locale: "en-US", numberingSystem: "latn")
    #expect(format.symbols.decimal == ".")
    #expect(format.symbols.group == ",")
    #expect(format.symbols.minusSign == "-")
    #expect(format.symbols.nan == "NaN")
    #expect(format.minimumGroupingDigits == 1)
    #expect(format.decimalPattern == "#,##0.###")
    #expect(format.percentPattern == "#,##0%")
  }

  @Test func aRegionTakesItsOwnData() {
    let format = LocaleNumberFormat.of(locale: "de-CH", numberingSystem: "latn")
    #expect(format.symbols.decimal == ".")
    #expect(format.symbols.group == "'")
  }

  @Test func aLocaleFallsBackToItsLanguage() {
    let format = LocaleNumberFormat.of(locale: "de-DE", numberingSystem: "latn")
    #expect(format.symbols.decimal == ",")
    #expect(format.symbols.group == ".")
    #expect(format.percentPattern == "#,##0\u{A0}%")
  }

  @Test func spanishGroupsFromFiveDigits() {
    #expect(LocaleNumberFormat.of(locale: "es", numberingSystem: "latn").minimumGroupingDigits == 2)
  }

  @Test func aLocaleHasSymbolsForItsNativeDigits() {
    let format = LocaleNumberFormat.of(locale: "ar", numberingSystem: "arab")
    #expect(format.symbols.decimal == "٫")
    #expect(format.symbols.minusSign == "\u{61C}-")
  }

  @Test func anotherNumberingSystemTakesTheLocalesLatinData() {
    let format = LocaleNumberFormat.of(locale: "de", numberingSystem: "hanidec")
    #expect(format.symbols.decimal == ",")
  }

  @Test func aLocaleWhoseScriptIsImpliedTakesThatScriptsData() {
    #expect(LocaleNumberFormat.of(locale: "zh-TW", numberingSystem: "latn").symbols.nan == "非數值")
    #expect(LocaleNumberFormat.of(locale: "zh-HK", numberingSystem: "latn").symbols.nan == "非數值")
    #expect(LocaleNumberFormat.of(locale: "zh-CN", numberingSystem: "latn").symbols.nan == "NaN")
    #expect(LocaleNumberFormat.of(locale: "zh", numberingSystem: "latn").symbols.nan == "NaN")
  }

  @Test func anUnknownLocaleTakesTheRootData() {
    let format = LocaleNumberFormat.of(locale: "zxx", numberingSystem: "latn")
    #expect(format.symbols.group == ",")
    #expect(format.symbols.infinity == "∞")
  }
}
