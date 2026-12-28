/// `scrollbar-color` and `scrollbar-width`, how a scroll container's
/// scrollbars look:
/// [CSS Scrollbars Styling 1](https://drafts.csswg.org/css-scrollbars-1/).
/// Nothing draws scrollbars from them yet, and `StyleOutput` does not
/// carry them.
enum ScrollbarProperties {
  /// `auto | <color>{2}`, the thumb's color then the track's, initially
  /// `auto`; inherited.
  static let colorProperty = UncarriedProperty(name: "scrollbar-color", isInherited: true)

  /// `auto | thin | none`, initially `auto`; not inherited.
  static let widthProperty = UncarriedProperty(name: "scrollbar-width", isInherited: false)

  static let scrollbarColor = PropertyDefinition.uncarried(colorProperty) { cursor in
    if cursor.consumeKeyword("auto") { return .keyword("auto") }
    guard let thumb = ValueGrammar.color(&cursor), let track = ValueGrammar.color(&cursor)
    else { return nil }
    return .list([thumb, track])
  }

  static let scrollbarWidth = PropertyDefinition.uncarried(widthProperty) { cursor in
    ValueGrammar.keyword(&cursor, ["auto", "none", "thin"])
  }
}
