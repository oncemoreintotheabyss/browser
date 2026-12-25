import Testing

/// Intl.NumberFormat (ECMA-402 section 16) for the decimal and percent
/// styles.
@Suite struct IntlNumberFormatTests {
  @Test(arguments: [
    ("Intl.NumberFormat.length", "0"),
    ("Object.prototype.toString.call(Intl.NumberFormat())", "[object Intl.NumberFormat]"),
    ("new Intl.NumberFormat('en').format(1234567.891)", "1,234,567.891"),
    ("new Intl.NumberFormat('de').format(-1234.5)", "-1.234,5"),
    ("new Intl.NumberFormat('en', { style: 'percent' }).format(0.256)", "26%"),
    ("new Intl.NumberFormat('en', { useGrouping: false }).format(12345)", "12345"),
    ("new Intl.NumberFormat('en', { signDisplay: 'always' }).format(5)", "+5"),
    ("new Intl.NumberFormat('en', { maximumFractionDigits: 1 }).format('1.25')", "1.3"),
    ("new Intl.NumberFormat('en').format(12345678901234567890n)", "12,345,678,901,234,567,890"),
    ("new Intl.NumberFormat('en-u-nu-arab').format(12)", "١٢"),
    ("new Intl.NumberFormat('en').format(-0)", "-0"),
    ("new Intl.NumberFormat('en').format(NaN)", "NaN"),
    ("var f = new Intl.NumberFormat('en').format; f === new Intl.NumberFormat().format", "false"),
    ("var n = new Intl.NumberFormat('en'); n.format === n.format", "true"),
    ("[1000].map(new Intl.NumberFormat('en').format).join()", "1,000"),
    (
      "new Intl.NumberFormat('en').formatToParts(-1.5).map((p) => p.type).join()",
      "minusSign,integer,decimal,fraction"
    ),
    ("new Intl.NumberFormat('en-u-nu-thai').resolvedOptions().locale", "en-u-nu-thai"),
    ("new Intl.NumberFormat('en', { numberingSystem: 'thai' }).resolvedOptions().locale", "en"),
    (
      "new Intl.NumberFormat('en', { style: 'currency', currency: 'eur' }).resolvedOptions()"
        + ".currency",
      "EUR"
    ),
    (
      "try { new Intl.NumberFormat('en', { style: 'currency' }) } catch (e) { e.name }",
      "TypeError"
    ),
    ("try { new Intl.NumberFormat('en', { unit: 'parsec' }) } catch (e) { e.name }", "RangeError"),
    (
      "Object.keys(new Intl.NumberFormat('en').resolvedOptions()).join()",
      "locale,numberingSystem,style,minimumIntegerDigits,minimumFractionDigits,"
        + "maximumFractionDigits,useGrouping,notation,signDisplay,roundingIncrement,roundingMode,"
        + "roundingPriority,trailingZeroDisplay"
    ),
    ("Intl.NumberFormat.supportedLocalesOf(['en', 'xx']).join()", "en"),
    ("(1234.5).toLocaleString('en')", "1,234.5"),
    ("(100000).toLocaleString('en-IN')", "1,00,000"),
    ("/^50\\s%$/.test((0.5).toLocaleString('fr', { style: 'percent' }))", "true"),
    ("(12345n).toLocaleString('de')", "12.345"),
  ])
  func numberFormat(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  /// Each case: the options after `style: 'currency'`, what is done with the
  /// formatter, and the result.
  @Test(arguments: [
    ("currency: 'USD'", "format(-1234.5)", "-$1,234.50"),
    ("currency: 'JPY'", "format(1234.5)", "¥1,235"),
    ("currency: 'KWD'", "resolvedOptions().maximumFractionDigits", "3"),
    ("currency: 'USD', currencySign: 'accounting'", "format(-5)", "($5.00)"),
    ("currency: 'USD', currencyDisplay: 'name'", "format(2)", "2.00 US dollars"),
    (
      "currency: 'EUR', currencyDisplay: 'code'", "formatToParts(1).map((p) => p.type).join()",
      "currency,literal,integer,decimal,fraction"
    ),
  ])
  func currencyStyle(_ options: String, _ use: String, _ expected: String) {
    let source = "new Intl.NumberFormat('en', { style: 'currency', \(options) }).\(use)"
    #expect(evaluate(source) == expected)
  }

  @Test(arguments: [
    ("{ style: 'unit', unit: 'kilometer-per-hour' }", "format(50)", "50 km/h"),
    ("{ style: 'unit', unit: 'megabyte', unitDisplay: 'long' }", "format(2)", "2 megabytes"),
    ("{ notation: 'compact' }", "format(1234)", "1.2K"),
    ("{ notation: 'compact', compactDisplay: 'long' }", "format(5e6)", "5 million"),
    ("{ notation: 'scientific' }", "format(12345)", "1.235E4"),
    ("{ notation: 'engineering' }", "format(12345)", "12.345E3"),
  ])
  func unitStyleAndNotations(_ options: String, _ use: String, _ expected: String) {
    #expect(evaluate("new Intl.NumberFormat('en', \(options)).\(use)") == expected)
  }

  @Test func toLocaleStringWritesTheCurrencyStyle() {
    let source = "(5).toLocaleString('de', { style: 'currency', currency: 'EUR' })"
    #expect(evaluate(source) == "5,00\u{A0}€")
  }
}
