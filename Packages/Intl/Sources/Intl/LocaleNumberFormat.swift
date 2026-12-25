/// What a locale writes numbers with in one numbering system: its symbols,
/// its minimum grouping digits, and its standard decimal and percent
/// patterns, from CLDR's `numbers.json`.
public struct LocaleNumberFormat: Hashable, Sendable {
  public let symbols: NumberSymbols
  /// How many digits must come before the first group separator for
  /// grouping to start, as `useGrouping: "auto"` asks.
  public let minimumGroupingDigits: Int
  /// The standard decimal pattern, such as `#,##0.###`.
  public let decimalPattern: String
  /// The standard percent pattern, such as `#,##0%`.
  public let percentPattern: String

  /// A locale's data for a numbering system. The locale, a language tag
  /// without extensions, falls back by dropping its last subtag, then to
  /// CLDR's root; a numbering system the locale has no symbols for takes
  /// the locale's `latn` data, as ICU does.
  public static func of(locale: String, numberingSystem: String) -> LocaleNumberFormat {
    let formats = NumberFormatData.standard.formats
    let fallbacks = fallbackChain(locale.lowercased())
    for system in [numberingSystem, "latn"] {
      if let format = fallbacks.lazy.compactMap({ formats["\($0) \(system)"] }).first {
        return format
      }
    }
    preconditionFailure("Intl's number-formats.txt has no root latn data.")
  }

  /// A locale, then each of its prefixes, then `und`.
  private static func fallbackChain(_ locale: String) -> [String] {
    var subtags = locale.split(separator: "-")
    var chain: [String] = []
    while !subtags.isEmpty {
      chain.append(subtags.joined(separator: "-"))
      subtags.removeLast()
    }
    return chain + ["und"]
  }

  /// The fields of a `number-formats.txt` line after its locale and
  /// numbering system, or nil for a line that does not have them all.
  init?(_ fields: ArraySlice<String>) {
    guard fields.count == 12, let minimum = Int(fields[fields.startIndex]),
      let symbols = NumberSymbols(fields.dropFirst().prefix(9))
    else { return nil }
    self.symbols = symbols
    minimumGroupingDigits = minimum
    decimalPattern = fields[fields.endIndex - 2]
    percentPattern = fields[fields.endIndex - 1]
  }
}

/// The CLDR number formats, read once from `number-formats.txt`, keyed by
/// `locale system`.
struct NumberFormatData: Sendable {
  static let standard = NumberFormatData()

  let formats: [String: LocaleNumberFormat]

  private init() {
    var formats: [String: LocaleNumberFormat] = [:]
    for record in LocaleDataResource.records(named: "number-formats") where record.count == 14 {
      formats["\(record[0]) \(record[1])"] = LocaleNumberFormat(record.dropFirst(2))
    }
    self.formats = formats
  }
}
