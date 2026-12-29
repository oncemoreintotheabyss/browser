import StyleOutput

/// `scroll-snap-type`, `scroll-snap-align`, and `scroll-snap-stop`, which
/// make a scroll container snap and its boxes snap positions:
/// [CSS Scroll Snap 1](https://drafts.csswg.org/css-scroll-snap-1/).
/// None inherit. Nothing snaps yet.
enum ScrollSnapProperties {
  /// `none | [ x | y | block | inline | both | pair ] [ mandatory | proximity ]?`,
  /// initially `none`: the axis, then the strictness when written.
  static let scrollSnapType = PropertyDefinition.longhand(.scrollSnapType) { cursor in
    if cursor.consumeKeyword("none") { return .keyword("none") }
    let axes: Set<String> = ["block", "both", "inline", "pair", "x", "y"]
    guard let axis = ValueGrammar.keyword(&cursor, axes) else { return nil }
    guard let strictness = ValueGrammar.keyword(&cursor, ["mandatory", "proximity"]) else {
      return .list([axis])
    }
    return .list([axis, strictness])
  }

  /// `[ none | start | end | center ]{1,2}`, initially `none`: the block
  /// axis's alignment, then the inline axis's when written.
  static let scrollSnapAlign = PropertyDefinition.longhand(.scrollSnapAlign) { cursor in
    let alignments: Set<String> = ["center", "end", "none", "start"]
    guard let block = ValueGrammar.keyword(&cursor, alignments) else { return nil }
    guard let inline = ValueGrammar.keyword(&cursor, alignments) else { return .list([block]) }
    return .list([block, inline])
  }

  /// `normal | always`, initially `normal`.
  static let scrollSnapStop = PropertyDefinition.keyword(
    .scrollSnapStop, ValueGrammar.keywords(of: ScrollSnapStop.self))
}
