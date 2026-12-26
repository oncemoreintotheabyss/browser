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

  /// The smallest field the pattern shows: two dates that differ only in
  /// smaller fields are written as one, as ICU writes them.
  let smallestShown: DateTimeRangeField?

  init(pattern: DateTimePattern, locale: String) {
    let formats = IntervalFormatData.standard.formats(locale: locale)
    let fallbackText = formats["fallback"]?["-"] ?? "{0} – {1}"
    fallback = Self.fallback(fallbackText, pieces: pattern.pieces)
    smallestShown = pattern.pieces.compactMap(\.rangeField).max()
    let skeleton = IntervalSkeleton(pieces: pattern.pieces)
    if let fields = skeleton.match(in: formats) {
      add(fields, around: [], [], pattern: pattern)
    } else if !skeleton.timeOnly.isEmpty,
      let first = pattern.pieces.firstIndex(where: \.isTimeField),
      let last = pattern.pieces.lastIndex(where: \.isTimeField)
    {
      let before = Array(pattern.pieces[..<first])
      let after = Array(pattern.pieces[(last + 1)...])
      if let fields = skeleton.timeOnly.match(in: formats) {
        add(fields, around: before, after, pattern: pattern)
      } else {
        let time = Self.fallback(fallbackText, pieces: Array(pattern.pieces[first...last]))
        let shared = Self.shared(before) + time.parts + Self.shared(after)
        for field in DateTimeRangeField.timeFields {
          byField[field] = DateTimeRangePattern(parts: shared)
        }
      }
    }
    fillGaps()
  }

  private static func shared(_ pieces: [DateTimePattern.Piece]) -> [DateTimeRangePattern.Part] {
    pieces.isEmpty ? [] : [DateTimeRangePattern.Part(pieces: pieces, source: .shared)]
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
      byField[field] = DateTimeRangePattern(
        parts: Self.shared(before) + split.parts + Self.shared(after))
    }
  }

  /// CLDR's fallback, such as `{0} – {1}`, with the whole pattern, or its
  /// time, for each date.
  private static func fallback(_ text: String, pieces: [DateTimePattern.Piece])
    -> DateTimeRangePattern
  {
    var parts: [DateTimeRangePattern.Part] = []
    var rest = Substring(text)
    while !rest.isEmpty {
      if rest.hasPrefix("{0}") || rest.hasPrefix("{1}") {
        let source: RangeSource = rest.hasPrefix("{0}") ? .startRange : .endRange
        parts.append(DateTimeRangePattern.Part(pieces: pieces, source: source))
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

  /// An interval pattern split where its first field repeats. Each half's
  /// span runs from its first to its last field of a kind the other half
  /// has too, and the rest (a month or a year written once, the
  /// separator) is shared, as ICU reports the spans: `MMM d – d, y` writes
  /// the month and year once.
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
    guard let middle else { return nil }
    let firstKinds = Set(pieces[..<middle].compactMap(\.fieldKind))
    let secondKinds = Set(pieces[middle...].compactMap(\.fieldKind))
    let inSecond = { (piece: DateTimePattern.Piece) in piece.fieldKind.map(secondKinds.contains) }
    let inFirst = { (piece: DateTimePattern.Piece) in piece.fieldKind.map(firstKinds.contains) }
    guard let startFirst = pieces[..<middle].firstIndex(where: { inSecond($0) == true }),
      let startLast = pieces[..<middle].lastIndex(where: { inSecond($0) == true }),
      let endFirst = pieces[middle...].firstIndex(where: { inFirst($0) == true }),
      let endLast = pieces[middle...].lastIndex(where: { inFirst($0) == true })
    else { return nil }
    let runs: [(Range<Int>, RangeSource)] = [
      (0..<startFirst, .shared), (startFirst..<startLast + 1, .startRange),
      (startLast + 1..<endFirst, .shared), (endFirst..<endLast + 1, .endRange),
      (endLast + 1..<pieces.count, .shared),
    ]
    let parts = runs.filter { !$0.0.isEmpty }.map { range, source in
      DateTimeRangePattern.Part(pieces: Array(pieces[range]), source: source)
    }
    return DateTimeRangePattern(parts: parts)
  }
}
