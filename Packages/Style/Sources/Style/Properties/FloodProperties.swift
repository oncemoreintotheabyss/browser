/// `flood-color` and `flood-opacity`, the color and opacity of `feFlood`
/// and `feDropShadow`:
/// [Filter Effects 1](https://drafts.fxtf.org/filter-effects-1/#FloodColorProperty).
/// Nothing filters yet, and `StyleOutput` does not carry them.
enum FloodProperties {
  /// `<color>`, initially `black`; not inherited.
  static let floodColorProperty = UncarriedProperty(name: "flood-color", isInherited: false)

  /// `<alpha-value>`, initially 1; not inherited. Kept as a number, to be
  /// clamped to [0, 1] when computed.
  static let floodOpacityProperty = UncarriedProperty(name: "flood-opacity", isInherited: false)

  static let floodColor = PropertyDefinition.uncarried(floodColorProperty, ValueGrammar.color)

  static let floodOpacity = PropertyDefinition.uncarried(floodOpacityProperty) { cursor in
    cursor.consumeNumberOrPercentage().map(SpecifiedValue.number)
  }
}
