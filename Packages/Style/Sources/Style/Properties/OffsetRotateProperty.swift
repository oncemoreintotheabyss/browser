/// `offset-rotate`: `[ auto | reverse ] || <angle>`, initially `auto`, not
/// inherited; how a box is turned along its `offset-path`:
/// [Motion Path 1](https://drafts.csswg.org/motion-1/#propdef-offset-rotate).
/// Nothing moves boxes yet, and `StyleOutput` does not carry it, so a
/// value is kept as written once it matches.
enum OffsetRotateProperty {
  static let property = UncarriedProperty(name: "offset-rotate", isInherited: false)

  static let definition = PropertyDefinition.uncarriedMatching(property, matches)

  static func matches(_ cursor: inout ValueCursor) -> Bool {
    var hasKeyword = false
    var hasAngle = false
    while !cursor.isAtEnd {
      if !hasKeyword, cursor.consumeKeyword("auto") || cursor.consumeKeyword("reverse") {
        hasKeyword = true
      } else if !hasAngle, cursor.consumeAngle() != nil {
        hasAngle = true
      } else {
        break
      }
    }
    return hasKeyword || hasAngle
  }
}
