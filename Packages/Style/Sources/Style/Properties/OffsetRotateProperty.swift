/// `offset-rotate`: `[ auto | reverse ] || <angle>`, initially `auto`, not
/// inherited; how a box is turned along its `offset-path`:
/// [Motion Path 1](https://drafts.csswg.org/motion-1/#propdef-offset-rotate).
/// Nothing moves boxes yet. A value is a list of its keyword, if any, then
/// its angle in degrees, if any.
enum OffsetRotateProperty {
  static let definition = PropertyDefinition.longhand(.offsetRotate, parse)

  static func parse(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    var keyword: String?
    var degrees: Double?
    while !cursor.isAtEnd {
      if keyword == nil, let parsed = ValueGrammar.keyword(&cursor, ["auto", "reverse"]) {
        guard case .keyword(let name) = parsed else { return nil }
        keyword = name
      } else if degrees == nil, let angle = cursor.consumeAngle() {
        degrees = angle
      } else {
        break
      }
    }
    let parts = [keyword.map(SpecifiedValue.keyword), degrees.map(SpecifiedValue.number)]
      .compactMap(\.self)
    return parts.isEmpty ? nil : .list(parts)
  }
}
