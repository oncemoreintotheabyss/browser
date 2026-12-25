/// The value grammars of the box alignment properties, CSS Box Alignment 3,
/// sections 4, 5, and 6. Each value is one keyword holding the words that
/// matter, in the order `getComputedStyle()` writes them: `first baseline`
/// as `baseline`, `safe` or `unsafe` before its position, and `legacy`
/// before its position. `flex-start` and `flex-end` stay as written; they
/// compute to `flow-start` and `flow-end`.
enum AlignmentGrammar {
  /// `<content-position>`, with `flow-start` and `flow-end`.
  private static let contentPositions: Set<String> = [
    "center", "end", "flex-end", "flex-start", "flow-end", "flow-start", "start",
  ]

  /// `<self-position>`, with `flow-start` and `flow-end`.
  private static let selfPositions: Set<String> = [
    "center", "end", "flex-end", "flex-start", "flow-end", "flow-start", "self-end", "self-start",
    "start",
  ]

  /// `<content-distribution>`.
  private static let distributions: Set<String> = [
    "space-around", "space-between", "space-evenly", "stretch",
  ]

  /// `align-content`: `normal | <baseline-position> | <content-distribution> |
  /// <overflow-position>? <content-position>`.
  static func alignContent(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    if let value = ValueGrammar.keyword(&cursor, distributions.union(["normal"])) { return value }
    return baseline(&cursor) ?? positioned(&cursor, contentPositions)
  }

  /// `justify-content`: `normal | <content-distribution> |
  /// <overflow-position>? [ <content-position> | left | right ]`.
  static func justifyContent(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    if let value = ValueGrammar.keyword(&cursor, distributions.union(["normal"])) { return value }
    return positioned(&cursor, contentPositions.union(["left", "right"]))
  }

  /// `align-items` and `align-self`: `normal | stretch | <baseline-position> |
  /// <overflow-position>? [ normal | <self-position> ]`, with `auto` for
  /// `align-self`.
  static func alignSelf(_ cursor: inout ValueCursor, allowsAuto: Bool) -> SpecifiedValue? {
    if let value = ValueGrammar.keyword(&cursor, allowsAuto ? ["auto", "stretch"] : ["stretch"]) {
      return value
    }
    return baseline(&cursor) ?? positioned(&cursor, selfPositions.union(["normal"]))
  }

  /// `justify-self`: `align-self`'s grammar with `left` and `right`.
  static func justifySelf(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    if let value = ValueGrammar.keyword(&cursor, ["auto", "stretch"]) { return value }
    return baseline(&cursor) ?? positioned(&cursor, justifyPositions)
  }

  /// What `justify-self` and `justify-items` take after `safe` or `unsafe`.
  private static let justifyPositions = selfPositions.union(["left", "normal", "right"])

  /// `justify-items`: `align-items`' grammar with `left` and `right`, and
  /// `legacy && [ left | right | center ]?`.
  static func justifyItems(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    if let value = cursor.attempt(legacy) { return value }
    if let value = ValueGrammar.keyword(&cursor, ["stretch"]) { return value }
    return baseline(&cursor) ?? positioned(&cursor, justifyPositions)
  }

  /// `<baseline-position>`: `[ first | last ]? baseline`.
  private static func baseline(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    cursor.attempt { cursor in
      let isLast = cursor.consumeKeyword("last")
      if !isLast { _ = cursor.consumeKeyword("first") }
      guard cursor.consumeKeyword("baseline") else { return nil }
      return .keyword(isLast ? "last baseline" : "baseline")
    }
  }

  /// One of `keywords`, after an optional `safe` or `unsafe`.
  private static func positioned(_ cursor: inout ValueCursor, _ keywords: Set<String>)
    -> SpecifiedValue?
  {
    cursor.attempt { cursor in
      var overflow = ""
      if cursor.consumeKeyword("safe") {
        overflow = "safe "
      } else if cursor.consumeKeyword("unsafe") {
        overflow = "unsafe "
      }
      guard let keyword = cursor.nextKeyword, keywords.contains(keyword) else { return nil }
      _ = cursor.consume()
      return .keyword(overflow + keyword)
    }
  }

  /// `legacy && [ left | right | center ]?`, written `legacy` and then the
  /// position.
  private static func legacy(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    var position = legacyPosition(&cursor)
    guard cursor.consumeKeyword("legacy") else { return nil }
    if position == nil { position = legacyPosition(&cursor) }
    return .keyword(["legacy", position].compactMap(\.self).joined(separator: " "))
  }

  private static func legacyPosition(_ cursor: inout ValueCursor) -> String? {
    guard let keyword = cursor.nextKeyword, ["center", "left", "right"].contains(keyword) else {
      return nil
    }
    _ = cursor.consume()
    return keyword
  }
}
