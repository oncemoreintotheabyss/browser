import StyleOutput

/// `scrollbar-color` and `scrollbar-width`, how a scroll container's
/// scrollbars look:
/// [CSS Scrollbars Styling 1](https://drafts.csswg.org/css-scrollbars-1/).
/// Nothing draws scrollbars from them yet.
enum ScrollbarProperties {
  /// `auto | <color>{2}`, the thumb's color then the track's, initially
  /// `auto`; inherited.
  static let scrollbarColor = PropertyDefinition.longhand(.scrollbarColor) { cursor in
    if cursor.consumeKeyword("auto") { return .keyword("auto") }
    guard let thumb = ValueGrammar.color(&cursor), let track = ValueGrammar.color(&cursor)
    else { return nil }
    return .list([thumb, track])
  }

  /// `auto | thin | none`, initially `auto`; not inherited.
  static let scrollbarWidth = PropertyDefinition.keyword(
    .scrollbarWidth, ValueGrammar.keywords(of: ScrollbarWidth.self))
}
