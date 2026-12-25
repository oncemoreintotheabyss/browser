/// What a locale writes amounts of money with in one numbering system: its
/// standard and accounting currency patterns, the text it puts between a
/// currency's letters and a digit, and the patterns that put a number beside
/// a currency's name, from CLDR's `numbers.json`.
public struct LocaleCurrencyFormat: Hashable, Sendable {
  /// The locale asked for, whose unit patterns are looked up.
  var locale: String
  /// The numbering system the data was found for, after falling back.
  let numberingSystem: String
  /// The standard currency pattern, such as `¤#,##0.00`.
  public let standardPattern: String
  /// The accounting currency pattern, such as `¤#,##0.00;(¤#,##0.00)`.
  public let accountingPattern: String
  /// UTS 35's currency spacing: what goes between a currency symbol that
  /// ends (or starts) with a letter or digit and the digit beside it.
  public let insertBetween: String

  /// A locale's data for a numbering system, falling back as
  /// `LocaleNumberFormat.of(locale:numberingSystem:)` does.
  public static func of(locale: String, numberingSystem: String) -> LocaleCurrencyFormat {
    let formats = CurrencyFormatData.standard.formats
    let fallbacks = LocaleFallback.chain(locale)
    for system in [numberingSystem, "latn"] {
      if var format = fallbacks.lazy.compactMap({ formats["\($0) \(system)"] }).first {
        format.locale = locale
        return format
      }
    }
    preconditionFailure("Intl's currency-formats.txt has no root latn data.")
  }

  /// The pattern for a plural category that puts a number (`{0}`) beside a
  /// currency's plural name (`{1}`), for `currencyDisplay: "name"`: the
  /// category's own, else `other`'s, else `{0} {1}`.
  public func unitPattern(_ category: String) -> String {
    let patterns = CurrencyFormatData.standard.unitPatterns
    let fallbacks = LocaleFallback.chain(locale)
    for each in [category, "other"] {
      if let pattern = fallbacks.lazy.compactMap({ patterns["\($0) \(numberingSystem) \(each)"] })
        .first
      {
        return pattern
      }
    }
    return "{0} {1}"
  }
}

/// The CLDR currency formats, read once from `currency-formats.txt`, keyed by
/// `locale system`, and the unit patterns from `currency-unit-patterns.txt`,
/// keyed by `locale system category`.
struct CurrencyFormatData: Sendable {
  static let standard = CurrencyFormatData()

  let formats: [String: LocaleCurrencyFormat]
  let unitPatterns: [String: String]

  private init() {
    var formats: [String: LocaleCurrencyFormat] = [:]
    for record in LocaleDataResource.records(named: "currency-formats") where record.count == 5 {
      formats["\(record[0]) \(record[1])"] = LocaleCurrencyFormat(
        locale: record[0], numberingSystem: record[1], standardPattern: record[2],
        accountingPattern: record[3], insertBetween: record[4])
    }
    self.formats = formats
    var unitPatterns: [String: String] = [:]
    for record in LocaleDataResource.records(named: "currency-unit-patterns", fieldCount: 4)
    where record.count == 4 {
      unitPatterns["\(record[0]) \(record[1]) \(record[2])"] = record[3]
    }
    self.unitPatterns = unitPatterns
  }
}
