/// One component value of a `<bg-position>`: a keyword or an offset.
///
/// [CSS Backgrounds 3, section 2.6](https://drafts.csswg.org/css-backgrounds-3/#background-position):
/// one value (the other axis `center`), two values (horizontal first,
/// unless keywords say otherwise), or three or four values, each keyword
/// optionally followed by an offset from that edge.
enum PositionPart: Hashable {
  case keyword(String)
  case length(SpecifiedLength)

  private static let horizontalKeywords: Set<String> = [
    "center", "left", "right", "x-end", "x-start",
  ]
  private static let verticalKeywords: Set<String> = [
    "bottom", "center", "top", "y-end", "y-start",
  ]
  private static let logicalKeywords: Set<String> = ["x-end", "x-start", "y-end", "y-start"]

  static func parse(_ cursor: inout ValueCursor) -> Self? {
    parse(&cursor, allowsLogical: false)
  }

  /// A part of CSS Values 5's `<position>`, which also takes the logical
  /// `x-start`, `x-end`, `y-start`, and `y-end` (section 9.1, tentative).
  static func parseAllowingLogical(_ cursor: inout ValueCursor) -> Self? {
    parse(&cursor, allowsLogical: true)
  }

  private static func parse(_ cursor: inout ValueCursor, allowsLogical: Bool) -> Self? {
    if let keyword = cursor.nextKeyword,
      horizontalKeywords.contains(keyword) || verticalKeywords.contains(keyword),
      allowsLogical || !logicalKeywords.contains(keyword)
    {
      _ = cursor.consume()
      return .keyword(keyword)
    }
    return cursor.consumeLength(allowsPercentage: true).map(Self.length)
  }

  /// The horizontal and vertical offsets `parts` say, or nil when they are
  /// not a position.
  static func axes(of parts: [Self]) -> (horizontal: PositionOffset, vertical: PositionOffset)? {
    switch parts.count {
    case 1: oneValue(parts[0])
    case 2: twoValues(parts[0], parts[1])
    default: edgeOffsets(parts)
    }
  }

  private static func oneValue(_ part: Self) -> (PositionOffset, PositionOffset)? {
    switch part {
    case .length(let length): (PositionOffset(offset: length), .center)
    case .keyword(let keyword) where isVertical(keyword) == true: (.center, offset(part, nil))
    case .keyword: (offset(part, nil), .center)
    }
  }

  private static func twoValues(_ first: Self, _ second: Self) -> (PositionOffset, PositionOffset)?
  {
    if fits(first, horizontalKeywords), fits(second, verticalKeywords) {
      return (offset(first, nil), offset(second, nil))
    }
    // Keywords may come vertical first: `top left`.
    if case .keyword = first, case .keyword = second, fits(first, verticalKeywords),
      fits(second, horizontalKeywords)
    {
      return (offset(second, nil), offset(first, nil))
    }
    return nil
  }

  /// Three or four values: two keywords, one per axis, each but `center`
  /// optionally followed by its offset.
  private static func edgeOffsets(_ parts: [Self]) -> (PositionOffset, PositionOffset)? {
    var pairs: [(keyword: String, length: SpecifiedLength?)] = []
    var index = 0
    while index < parts.count {
      guard case .keyword(let keyword) = parts[index] else { return nil }
      var length: SpecifiedLength?
      if index + 1 < parts.count, case .length(let value) = parts[index + 1] {
        guard keyword != "center" else { return nil }
        length = value
        index += 1
      }
      index += 1
      pairs.append((keyword, length))
    }
    guard pairs.count == 2 else { return nil }
    let first = offset(.keyword(pairs[0].keyword), pairs[0].length)
    let second = offset(.keyword(pairs[1].keyword), pairs[1].length)
    switch (isVertical(pairs[0].keyword), isVertical(pairs[1].keyword)) {
    case (false?, true?), (false?, nil), (nil, true?), (nil, nil): return (first, second)
    case (true?, false?), (true?, nil), (nil, false?): return (second, first)
    default: return nil
    }
  }

  /// True for `top`, `bottom`, `y-start`, and `y-end`, false for `left`,
  /// `right`, `x-start`, and `x-end`, nil for `center`, which fits either
  /// axis.
  private static func isVertical(_ keyword: String) -> Bool? {
    switch keyword {
    case "bottom", "top", "y-end", "y-start": true
    case "left", "right", "x-end", "x-start": false
    default: nil
    }
  }

  private static func fits(_ part: Self, _ keywords: Set<String>) -> Bool {
    switch part {
    case .length: true
    case .keyword(let keyword): keywords.contains(keyword)
    }
  }

  /// The offset a keyword (with an offset from its edge) or a length means.
  private static func offset(_ part: Self, _ length: SpecifiedLength?) -> PositionOffset {
    switch part {
    case .length(let value): return PositionOffset(offset: value)
    case .keyword("center"): return .center
    case .keyword("right"), .keyword("bottom"):
      return length.map { PositionOffset(isFromFarEdge: true, offset: $0) } ?? .far
    case .keyword("x-start"), .keyword("y-start"):
      return PositionOffset(isLogical: true, offset: length ?? .percent(0))
    case .keyword("x-end"), .keyword("y-end"):
      return PositionOffset(isFromFarEdge: true, isLogical: true, offset: length ?? .percent(0))
    case .keyword:
      return length.map { PositionOffset(offset: $0) } ?? .near
    }
  }
}
