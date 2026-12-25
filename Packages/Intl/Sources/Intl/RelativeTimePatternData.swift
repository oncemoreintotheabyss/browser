/// CLDR's relative time patterns, `locale kind field pattern` lines from
/// `relative-time-patterns.txt`, read the first time they are used.
struct RelativeTimePatternData: Sendable {
  static let standard = RelativeTimePatternData()

  /// Each pattern, keyed by `locale kind field`.
  let patterns: [String: String]

  private init() {
    var patterns: [String: String] = [:]
    for record in LocaleDataResource.records(named: "relative-time-patterns", fieldCount: 4)
    where record.count == 4 {
      patterns["\(record[0]) \(record[1]) \(record[2])"] = record[3]
    }
    self.patterns = patterns
  }

  /// A pattern in the first locale of the fallback chain that has it, or
  /// nil.
  func pattern(locale: String, kind: String, field: String) -> String? {
    LocaleFallback.chain(locale).lazy.compactMap { patterns["\($0) \(kind) \(field)"] }.first
  }
}
