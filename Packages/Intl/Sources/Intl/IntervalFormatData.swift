/// CLDR's interval formats of the Gregorian calendar, `locale skeleton
/// field pattern` lines from `interval-formats.txt`, read the first time
/// they are used.
struct IntervalFormatData: Sendable {
  static let standard = IntervalFormatData()

  /// Each locale's patterns, by skeleton and then by the letter of the
  /// greatest difference; the skeleton `fallback` holds the fallback under
  /// `-`.
  let patterns: [String: [String: [Character: String]]]

  private init() {
    var patterns: [String: [String: [Character: String]]] = [:]
    for record in LocaleDataResource.records(named: "interval-formats", fieldCount: 4)
    where record.count == 4 {
      guard let field = record[2].first else { continue }
      patterns[record[0], default: [:]][record[1], default: [:]][field] = record[3]
    }
    self.patterns = patterns
  }

  /// A locale's interval formats by skeleton: each skeleton and field of
  /// the first locale of the fallback chain that has it.
  func formats(locale: String) -> [String: [Character: String]] {
    var formats: [String: [Character: String]] = [:]
    for each in LocaleFallback.chain(locale).reversed() {
      for (skeleton, fields) in patterns[each] ?? [:] {
        formats[skeleton, default: [:]].merge(fields) { _, nearer in nearer }
      }
    }
    return formats
  }
}
