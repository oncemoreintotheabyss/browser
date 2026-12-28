/// `offset-position`: `normal | auto | <position>`, initially `normal`, not
/// inherited; where an `offset-path` starts:
/// [Motion Path 1](https://drafts.csswg.org/motion-1/#propdef-offset-position).
/// Nothing moves boxes yet, and `StyleOutput` does not carry it.
enum OffsetPositionProperty {
  static let property = UncarriedProperty(name: "offset-position", isInherited: false)

  static let definition = PropertyDefinition.uncarried(property, parse)

  static func parse(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    ValueGrammar.keyword(&cursor, ["auto", "normal"]) ?? ObjectPositionProperty.parse(&cursor)
  }
}
