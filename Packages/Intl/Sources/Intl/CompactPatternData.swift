/// CLDR's compact decimal patterns, `locale kind field pattern` lines from
/// `compact-patterns.txt`, read the first time they are used: the kind a
/// numbering system and style (`latn-short`), the field a power of ten and
/// plural category (`1000-one`), and the pattern such as `0K`.
struct CompactPatternData: Sendable {
  static let standard = CompactPatternData()

  /// The highest power of ten CLDR has a pattern for.
  static let highestPower = 14

  /// Each pattern, keyed by `locale kind field`.
  let patterns: [String: String]

  private init() {
    var patterns: [String: String] = [:]
    for record in LocaleDataResource.records(named: "compact-patterns", fieldCount: 4)
    where record.count == 4 {
      patterns["\(record[0]) \(record[1]) \(record[2])"] = record[3]
    }
    self.patterns = patterns
  }

  /// The pattern for numbers from `10^power` in a locale's numbering system
  /// (or its `latn` one where it has none) for a plural category, which
  /// falls back to `other`; nil below a thousand.
  func pattern(
    locale: String, numberingSystem: String, display: CompactDisplay, power: Int, category: String
  ) -> String? {
    guard power >= 3 else { return nil }
    let key = "1" + String(repeating: "0", count: min(power, Self.highestPower))
    let chain = LocaleFallback.chain(locale)
    for system in [numberingSystem, "latn"] {
      let kind = "\(system)-\(display.rawValue)"
      for field in ["\(key)-\(category)", "\(key)-other"] {
        if let found = chain.lazy.compactMap({ patterns["\($0) \(kind) \(field)"] }).first {
          return found
        }
      }
    }
    return nil
  }
}
