import StyleOutput

/// `orphans` and `widows`, of CSS Fragmentation 3 (section 3.3): an
/// `<integer [1,∞]>`. Nothing fragments yet; they are computed for
/// `getComputedStyle()`.
enum FragmentationProperties {
  static let orphans = PropertyDefinition.longhand(.orphans) { cursor in
    ValueGrammar.integer(&cursor, atLeast: 1)
  }

  static let widows = PropertyDefinition.longhand(.widows) { cursor in
    ValueGrammar.integer(&cursor, atLeast: 1)
  }
}
