import StyleOutput

/// `flood-color` and `flood-opacity`, the color and opacity of `feFlood`
/// and `feDropShadow`:
/// [Filter Effects 1](https://drafts.fxtf.org/filter-effects-1/#FloodColorProperty).
/// Nothing filters yet.
enum FloodProperties {
  /// `<color>`, initially `black`; not inherited.
  static let floodColor = PropertyDefinition.longhand(.floodColor, ValueGrammar.color)

  /// `<alpha-value>`, initially 1; not inherited. Kept as a number, to be
  /// clamped to [0, 1] when computed.
  static let floodOpacity = PropertyDefinition.longhand(.floodOpacity) { cursor in
    cursor.consumeNumberOrPercentage().map(SpecifiedValue.number)
  }
}
