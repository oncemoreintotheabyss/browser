/// `offset-anchor`: `auto | <position>`, initially `auto`, not inherited;
/// the point of the box that is put on its `offset-path`:
/// [Motion Path 1](https://drafts.csswg.org/motion-1/#propdef-offset-anchor).
/// Nothing moves boxes yet, and `StyleOutput` does not carry it.
enum OffsetAnchorProperty {
  static let property = UncarriedProperty(name: "offset-anchor", isInherited: false)

  static let definition = PropertyDefinition.uncarried(property, parse)

  static func parse(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    ValueGrammar.keyword(&cursor, ["auto"]) ?? ObjectPositionProperty.parse(&cursor)
  }
}
