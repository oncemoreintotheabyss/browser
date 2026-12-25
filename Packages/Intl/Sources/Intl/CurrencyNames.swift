/// What a locale calls a currency, from CLDR's `currencies.json`: its
/// symbols for `currencyDisplay: "symbol"` and `"narrowSymbol"`, and its
/// names for `"name"`. Each looks through the locale's fallback chain, and
/// where CLDR has nothing falls back as CLDR does, ending at the ISO 4217
/// code. The code is uppercase, the locale a language tag without
/// extensions.
public enum CurrencyNames {
  /// The currency's symbol, such as `$` or `US$`, else its code.
  public static func symbol(of currency: String, locale: String) -> String {
    CurrencyNameData.symbols.value(currency, "symbol", locale) ?? currency
  }

  /// The currency's narrow symbol, such as `$`, else its symbol.
  public static func narrowSymbol(of currency: String, locale: String) -> String {
    CurrencyNameData.symbols.value(currency, "narrow", locale)
      ?? symbol(of: currency, locale: locale)
  }

  /// The currency's name on its own, such as `US Dollar`, else its code.
  public static func name(of currency: String, locale: String) -> String {
    CurrencyNameData.names.value(currency, "name", locale) ?? currency
  }

  /// The currency's name beside a number of the plural category, such as
  /// `US dollars` for `other`: else the name for `other`, else its name.
  public static func pluralName(of currency: String, locale: String, category: String) -> String {
    if let name = CurrencyNameData.names.value(currency, category, locale) { return name }
    if category != "other" { return pluralName(of: currency, locale: locale, category: "other") }
    return name(of: currency, locale: locale)
  }
}

/// One of the currency name files, `locale code field value` lines, read the
/// first time it is used.
struct CurrencyNameData: Sendable {
  static let symbols = CurrencyNameData(resource: "currency-symbols")
  static let names = CurrencyNameData(resource: "currency-names")

  /// Each value, keyed by `locale code field`.
  let values: [String: String]

  private init(resource: String) {
    var values: [String: String] = [:]
    for record in LocaleDataResource.records(named: resource, fieldCount: 4) where record.count == 4
    {
      values["\(record[0]) \(record[1]) \(record[2])"] = record[3]
    }
    self.values = values
  }

  /// A currency's field in the first locale of the fallback chain that has
  /// it, or nil.
  func value(_ currency: String, _ field: String, _ locale: String) -> String? {
    LocaleFallback.chain(locale).lazy.compactMap { values["\($0) \(currency) \(field)"] }.first
  }
}
