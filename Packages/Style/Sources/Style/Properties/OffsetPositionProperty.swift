/// `offset-position`: `normal | auto | <position>`, initially `normal`, not
/// inherited; where an `offset-path` starts:
/// [Motion Path 1](https://drafts.csswg.org/motion-1/#propdef-offset-position).
/// Nothing moves boxes yet.
enum OffsetPositionProperty {
  static let definition = PropertyDefinition.longhand(.offsetPosition, parse)

  static func parse(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    ValueGrammar.keyword(&cursor, ["auto", "normal"]) ?? ObjectPositionProperty.parse(&cursor)
  }
}
