/// CLDR's unit patterns, `locale width unit field pattern` lines from
/// `unit-patterns.txt`, read the first time they are used.
struct UnitPatternData: Sendable {
  static let standard = UnitPatternData()

  /// Each pattern, keyed by `locale width unit field`.
  let patterns: [String: String]

  private init() {
    var patterns: [String: String] = [:]
    for record in LocaleDataResource.records(named: "unit-patterns", fieldCount: 5)
    where record.count == 5 {
      patterns["\(record[0]) \(record[1]) \(record[2]) \(record[3])"] = record[4]
    }
    self.patterns = patterns
  }

  /// A pattern in the first locale of the fallback chain that has it, or
  /// nil.
  func pattern(locale: String, display: UnitDisplay, unit: String, field: String) -> String? {
    LocaleFallback.chain(locale).lazy
      .compactMap { patterns["\($0) \(display.rawValue) \(unit) \(field)"] }.first
  }

  /// A unit's pattern for a plural category, which falls back to `other`.
  func pattern(locale: String, display: UnitDisplay, unit: String, category: String) -> String? {
    pattern(locale: locale, display: display, unit: unit, field: category)
      ?? pattern(locale: locale, display: display, unit: unit, field: "other")
  }
}
