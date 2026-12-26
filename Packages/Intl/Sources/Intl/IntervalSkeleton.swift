/// The skeleton of a date and time pattern as CLDR's interval formats are
/// keyed, such as `yMMMd` for `MMM d, y`: each field by its kind, a month
/// by whether it is numeric, short, or long, and no day period or fraction
/// of a second, which go with the hour and the second.
struct IntervalSkeleton {
  /// The kinds of field, each with its count where the count matters.
  private let fields: [(kind: Character, count: Int)]

  init(pieces: [DateTimePattern.Piece]) {
    var fields: [(kind: Character, count: Int)] = []
    for piece in pieces {
      guard case .field(_, let count) = piece, let kind = piece.fieldKind,
        Self.order.contains(kind), !fields.contains(where: { $0.kind == kind })
      else { continue }
      fields.append((kind, kind == "M" ? min(count, 4) : 1))
    }
    self.fields = fields.sorted {
      (Self.order.firstIndex(of: $0.kind) ?? 0) < (Self.order.firstIndex(of: $1.kind) ?? 0)
    }
  }

  private init(fields: [(kind: Character, count: Int)]) {
    self.fields = fields
  }

  /// The kinds a key has, in the order CLDR writes them.
  private static let order: [Character] = ["G", "y", "M", "E", "d", "B", "h", "H", "m", "s", "v"]
  private static let timeKinds: Set<Character> = ["B", "h", "H", "m", "s", "v"]

  /// The key, such as `yMMMd`.
  var key: String {
    fields.map { String(repeating: $0.kind, count: $0.kind == "M" && $0.count <= 2 ? 1 : $0.count) }
      .joined()
  }

  /// Whether the skeleton has no fields, and so matches nothing.
  var isEmpty: Bool { fields.isEmpty }

  /// The time's fields alone, where there are a date's too; else a
  /// skeleton that matches nothing.
  var timeOnly: IntervalSkeleton {
    let time = fields.filter { Self.timeKinds.contains($0.kind) }
    guard !time.isEmpty, time.count < fields.count else { return IntervalSkeleton(fields: []) }
    return IntervalSkeleton(fields: time)
  }

  /// The interval formats of the skeleton, or of the skeleton with a long
  /// month made short, which `adjusted(_:to:)` widens back.
  func match(in formats: [String: [Character: String]]) -> [Character: String]? {
    guard !fields.isEmpty else { return nil }
    let shortened = key.replacing("MMMM", with: "MMM")
    return formats[key] ?? formats[shortened]
  }

  /// An interval pattern with each field written as the format's field of
  /// the same kind is, so that `M/d/y – M/d/y` becomes `M/d/yy – M/d/yy`
  /// for `M/d/yy`.
  static func adjusted(_ interval: DateTimePattern, to format: DateTimePattern) -> DateTimePattern {
    var formatFields: [Character: DateTimePattern.Piece] = [:]
    for piece in format.pieces {
      if let kind = piece.fieldKind, formatFields[kind] == nil { formatFields[kind] = piece }
    }
    let pieces = interval.pieces.map { piece in
      piece.fieldKind.flatMap { formatFields[$0] } ?? piece
    }
    return DateTimePattern(pieces: pieces)
  }
}

extension DateTimePattern.Piece {
  /// The kind of a field, one letter for the letters that write the same
  /// thing (`y` for `y`, `Y`, `u`, and `r`; `h` for the 12-hour letters),
  /// or nil for a literal.
  var fieldKind: Character? {
    guard case .field(let letter, _) = self else { return nil }
    switch letter {
    case "y", "Y", "u", "r": return "y"
    case "M", "L": return "M"
    case "E", "c", "e": return "E"
    case "a", "b": return "a"
    case "h", "K": return "h"
    case "H", "k": return "H"
    case "z", "Z", "O", "v", "V", "X", "x": return "v"
    default: return letter
    }
  }

  /// The range field a field shows, or nil for a literal or a field that
  /// is none of them, such as a time zone's name.
  var rangeField: DateTimeRangeField? {
    switch fieldKind {
    case "G": .era
    case "y": .year
    case "M": .month
    case "d", "E": .day
    case "a": .amPm
    case "B": .dayPeriod
    case "h", "H": .hour
    case "m": .minute
    case "s": .second
    case "S": .fractionalSecond
    default: nil
    }
  }

  /// Whether the piece is a field of the time of day.
  var isTimeField: Bool {
    guard let kind = fieldKind else { return false }
    return ["a", "B", "h", "H", "m", "s", "S", "v"].contains(kind)
  }
}
