import StyleOutput

/// The properties that cut a `-webkit-box` to a number of lines.
enum WebKitBoxProperties {
  /// `-webkit-box-orient`: see `WebKitBoxOrient`.
  static let boxOrient = PropertyDefinition.keyword(
    .webkitBoxOrient, ValueGrammar.keywords(of: WebKitBoxOrient.self))

  /// `-webkit-line-clamp`: `none | <integer [1,∞]>`
  /// ([CSS Overflow 4, section 5.1.1](https://drafts.csswg.org/css-overflow-4/#propdef--webkit-line-clamp)).
  static let lineClamp = PropertyDefinition.longhand(.webkitLineClamp) { cursor in
    ValueGrammar.keyword(&cursor, ["none"]) ?? ValueGrammar.integer(&cursor, atLeast: 1)
  }
}
