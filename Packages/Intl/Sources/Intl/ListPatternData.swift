/// CLDR's list patterns, `locale kind field pattern` lines from
/// `list-patterns.txt`, read the first time they are used.
struct ListPatternData: Sendable {
  static let standard = ListPatternData()

  /// Each pattern, keyed by `locale kind field`.
  let patterns: [String: String]

  private init() {
    var patterns: [String: String] = [:]
    for record in LocaleDataResource.records(named: "list-patterns", fieldCount: 4)
    where record.count == 4 {
      patterns["\(record[0]) \(record[1]) \(record[2])"] = record[3]
    }
    self.patterns = patterns
  }

  /// A pattern in the first locale of the fallback chain that has it, or
  /// CLDR root's `{0}, {1}`.
  func pattern(locale: String, kind: String, field: String) -> String {
    let found = LocaleFallback.chain(locale).lazy.compactMap { patterns["\($0) \(kind) \(field)"] }
    return found.first ?? "{0}, {1}"
  }
}
