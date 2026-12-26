/// A pattern for two dates: pieces of a date and time pattern, each run
/// written from the start of the range, its end, or both.
struct DateTimeRangePattern: Hashable {
  struct Part: Hashable {
    let pieces: [DateTimePattern.Piece]
    let source: RangeSource
  }

  let parts: [Part]
}

/// A format's [[rangePatterns]]: a pattern for each field two dates can
/// first differ in, from CLDR's interval formats for the skeleton of the
/// format's pattern, and [[Default]], CLDR's fallback with the pattern on
/// each side.
struct DateTimeRangePatterns {
  private(set) var byField: [DateTimeRangeField: DateTimeRangePattern] = [:]
  let fallback: DateTimeRangePattern

  init(pattern: DateTimePattern, locale: String) {
    let formats = IntervalFormatData.standard.formats(locale: locale)
    fallback = Self.fallback(formats["fallback"]?["-"] ?? "{0} – {1}", pattern: pattern)
    let skeleton = IntervalSkeleton(pieces: pattern.pieces)
    if let fields = skeleton.match(in: formats) {
      add(fields, around: [], [], pattern: pattern)
    } else if let fields = skeleton.timeOnly.match(in: formats),
      let first = pattern.pieces.firstIndex(where: \.isTimeField),
      let last = pattern.pieces.lastIndex(where: \.isTimeField)
    {
      let before = Array(pattern.pieces[..<first])
      let after = Array(pattern.pieces[(last + 1)...])
      add(fields, around: before, after, pattern: pattern)
    }
    fillGaps()
  }

  /// Gives a field without a pattern of its own the pattern of the next
  /// smaller field that has one, where a larger field has one too, and the
  /// day periods the hour's: two times whose day period differs differ in
  /// the hour, and CLDR keys no format by the day period alone.
  private mutating func fillGaps() {
    if let hour = byField[.hour] {
      byField[.amPm] = byField[.amPm] ?? hour
      byField[.dayPeriod] = byField[.dayPeriod] ?? hour
    }
    let fields = DateTimeRangeField.allCases
    guard let largest = fields.firstIndex(where: { byField[$0] != nil }) else { return }
    var smaller: DateTimeRangePattern?
    for field in fields[largest...].reversed() {
      if let own = byField[field] { smaller = own } else { byField[field] = smaller }
    }
  }

  /// Adds the interval formats of a skeleton, each between the pattern's
  /// pieces before and after it, which both dates share.
  private mutating func add(
    _ fields: [Character: String], around before: [DateTimePattern.Piece],
    _ after: [DateTimePattern.Piece], pattern: DateTimePattern
  ) {
    for (letter, text) in fields {
      guard let field = DateTimeRangeField(differenceLetter: letter) else { continue }
      let interval = IntervalSkeleton.adjusted(DateTimePattern(parsing: text), to: pattern)
      guard let split = Self.split(interval) else { continue }
      let shared = { (pieces: [DateTimePattern.Piece]) in
        pieces.isEmpty ? [] : [DateTimeRangePattern.Part(pieces: pieces, source: .shared)]
      }
      byField[field] = DateTimeRangePattern(parts: shared(before) + split.parts + shared(after))
    }
  }

  /// CLDR's fallback, such as `{0} – {1}`, with the whole pattern for each
  /// date.
  private static func fallback(_ text: String, pattern: DateTimePattern) -> DateTimeRangePattern {
    var parts: [DateTimeRangePattern.Part] = []
    var rest = Substring(text)
    while !rest.isEmpty {
      if rest.hasPrefix("{0}") || rest.hasPrefix("{1}") {
        let source: RangeSource = rest.hasPrefix("{0}") ? .startRange : .endRange
        parts.append(DateTimeRangePattern.Part(pieces: pattern.pieces, source: source))
        rest = rest.dropFirst(3)
      } else {
        let literal = rest.prefix { $0 != "{" }
        let text = literal.isEmpty ? String(rest.prefix(1)) : String(literal)
        parts.append(DateTimeRangePattern.Part(pieces: [.literal(text)], source: .shared))
        rest = rest.dropFirst(text.count)
      }
    }
    return DateTimeRangePattern(parts: parts)
  }

  /// An interval pattern split where its first field repeats: the first
  /// date's fields, then the second's up to the last of the fields the
  /// first has, with what is around and between them shared, as ICU
  /// reports their spans.
  static func split(_ interval: DateTimePattern) -> DateTimeRangePattern? {
    let pieces = interval.pieces
    var seen: Set<Character> = []
    var middle: Int?
    for (index, piece) in pieces.enumerated() {
      guard let kind = piece.fieldKind else { continue }
      if seen.contains(kind) {
        middle = index
        break
      }
      seen.insert(kind)
    }
    guard let middle, let startFirst = pieces.firstIndex(where: { $0.fieldKind != nil }),
      let startLast = pieces[..<middle].lastIndex(where: { $0.fieldKind != nil }),
      let endLast = pieces[middle...].lastIndex(where: { $0.fieldKind.map(seen.contains) == true })
    else { return nil }
    let runs: [(Range<Int>, RangeSource)] = [
      (0..<startFirst, .shared), (startFirst..<startLast + 1, .startRange),
      (startLast + 1..<middle, .shared), (middle..<endLast + 1, .endRange),
      (endLast + 1..<pieces.count, .shared),
    ]
    let parts = runs.filter { !$0.0.isEmpty }.map { range, source in
      DateTimeRangePattern.Part(pieces: Array(pieces[range]), source: source)
    }
    return DateTimeRangePattern(parts: parts)
  }
}
