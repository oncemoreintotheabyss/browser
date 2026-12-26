/// CLDR's patterns for a range of numbers, `locale system pattern` lines
/// from `range-patterns.txt`, read the first time they are used.
struct RangePatternData: Sendable {
  static let standard = RangePatternData()

  /// Each pattern, keyed by `locale system`.
  let patterns: [String: String]

  private init() {
    var patterns: [String: String] = [:]
    for record in LocaleDataResource.records(named: "range-patterns", fieldCount: 3)
    where record.count == 3 {
      patterns["\(record[0]) \(record[1])"] = record[2]
    }
    self.patterns = patterns
  }

  /// The pattern of the first locale of the fallback chain that has one for
  /// the numbering system, else for `latn`, else CLDR root's `{0}–{1}`.
  func pattern(locale: String, numberingSystem: String) -> String {
    let chain = LocaleFallback.chain(locale)
    for system in [numberingSystem, "latn"] {
      if let found = chain.lazy.compactMap({ patterns["\($0) \(system)"] }).first {
        return found
      }
    }
    return "{0}–{1}"
  }
}
