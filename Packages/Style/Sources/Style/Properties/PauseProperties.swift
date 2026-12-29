/// `pause-before`, `pause-after`, `rest-before`, `rest-after`, and their
/// shorthands `pause` and `rest`, the silences around an element's speech
/// and its content's:
/// [CSS Speech 1](https://drafts.csswg.org/css-speech-1/#pause-props).
/// Each longhand is `<time [0s,∞]> | none | x-weak | weak | medium | strong | x-strong`,
/// initially `none`, not inherited. Nothing speaks yet, and `StyleOutput`
/// does not carry them.
enum PauseProperties {
  /// The longhand `<name>-<edge>`: `name` is `pause` or `rest`, `edge`
  /// is `before` or `after`.
  static func longhand(_ name: String, _ edge: String) -> PropertyID {
    .uncarried(UncarriedProperty(name: "\(name)-\(edge)", isInherited: false))
  }

  static func definition(_ name: String, _ edge: String) -> PropertyDefinition {
    PropertyDefinition(longhands: [longhand(name, edge)]) { cursor in
      value(&cursor).map { [.specified($0)] }
    }
  }

  /// `<'pause-before'> <'pause-after'>?`, or the same for `rest`: "If only
  /// one value is given, it applies to both properties."
  static func shorthand(_ name: String) -> PropertyDefinition {
    .pair(longhand(name, "before"), longhand(name, "after"), value)
  }

  private static func value(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    if let seconds = cursor.consumeTime(range: .nonNegative) { return .times([seconds]) }
    let strengths: Set<String> = ["medium", "none", "strong", "weak", "x-strong", "x-weak"]
    return ValueGrammar.keyword(&cursor, strengths)
  }
}
