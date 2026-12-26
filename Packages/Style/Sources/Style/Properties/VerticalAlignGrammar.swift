import StyleOutput

/// `vertical-align` and its longhands, CSS Inline 3, sections 4.2 to 4.4.
///
/// The shorthand is `[ first | last ] || <'alignment-baseline'> || <'baseline-shift'>`, and
/// sets `baseline-source`, `alignment-baseline`, and `baseline-shift`; a part left out is set to
/// its initial value (`auto`, `baseline`, and `0`).
enum VerticalAlignGrammar {
  /// The values of `alignment-baseline`, CSS Inline 3, section 4.3.
  static let alignmentKeywords: Set<String> = [
    "alphabetic", "baseline", "central", "hanging", "ideographic", "mathematical", "middle",
    "text-bottom", "text-top",
  ]

  /// The keywords of `baseline-shift`, CSS Inline 3, section 4.4.
  static let shiftKeywords: Set<String> = ["bottom", "center", "sub", "super", "top"]

  /// `alignment-baseline`, section 4.3.
  static let alignmentBaseline = PropertyDefinition.keyword(
    .alignmentBaseline, alignmentKeywords)

  /// `baseline-shift`, section 4.4: `<length-percentage> | sub | super | top | center | bottom`.
  static let baselineShift = PropertyDefinition.longhand(.baselineShift, shift)

  /// `baseline-source`, section 4.5.
  static let baselineSource = PropertyDefinition.keyword(
    .baselineSource, ValueGrammar.keywords(of: BaselineSource.self))

  /// `dominant-baseline`, section 4.1: `auto` or one of `alignment-baseline`'s baselines other
  /// than `baseline`.
  static let dominantBaseline = PropertyDefinition.keyword(
    .dominantBaseline, ValueGrammar.keywords(of: DominantBaseline.self))

  /// The shorthand, section 4.2.
  static let verticalAlign = PropertyDefinition(
    longhands: [
      .physical(.baselineSource), .physical(.alignmentBaseline), .physical(.baselineShift),
    ]
  ) { cursor in
    var source: SpecifiedValue?
    var alignment: SpecifiedValue?
    var shift: SpecifiedValue?
    while !cursor.isAtEnd {
      if source == nil, let value = sourceKeyword(&cursor) {
        source = value
      } else if alignment == nil, let value = ValueGrammar.keyword(&cursor, alignmentKeywords) {
        alignment = value
      } else if shift == nil, let value = Self.shift(&cursor) {
        shift = value
      } else {
        return nil
      }
    }
    return [
      .specified(source ?? .keyword(BaselineSource.auto.rawValue)),
      .specified(alignment ?? .keyword(AlignmentBaseline.baseline.rawValue)),
      .specified(shift ?? .length(.zero)),
    ]
  }

  /// `first` or `last`: the shorthand has no `auto`.
  private static func sourceKeyword(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    ValueGrammar.keyword(&cursor, ["first", "last"])
  }

  private static func shift(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    ValueGrammar.keyword(&cursor, shiftKeywords) ?? ValueGrammar.lengthPercentage(&cursor)
  }
}
