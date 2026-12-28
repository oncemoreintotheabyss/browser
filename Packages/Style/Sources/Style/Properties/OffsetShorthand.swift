/// `offset`: `[ <'offset-position'>? [ <'offset-path'> [ <'offset-distance'>
/// || <'offset-rotate'> ]? ]? ]! [ / <'offset-anchor'> ]?`:
/// [Motion Path 1](https://drafts.csswg.org/motion-1/#propdef-offset).
/// The longhands it leaves out are set to their initial values.
enum OffsetShorthand {
  static let definition = PropertyDefinition(
    longhands: [
      OffsetPositionProperty.property, OffsetPathProperty.property,
      OffsetDistanceProperty.property, OffsetRotateProperty.property,
      OffsetAnchorProperty.property,
    ].map(PropertyID.uncarried),
    parse: parse)

  private static func parse(_ cursor: inout ValueCursor) -> [DeclaredValue]? {
    let position = cursor.attempt(OffsetPositionProperty.parse)
    var path: SpecifiedValue?
    var distance: SpecifiedValue?
    var rotate: SpecifiedValue?
    if let matched = cursor.attempt(UncarriedGrammar.matched(OffsetPathProperty.matches)) {
      path = matched
      while !cursor.isAtEnd {
        if distance == nil, let length = cursor.attempt(ValueGrammar.lengthPercentage) {
          distance = length
        } else if rotate == nil,
          let matched = cursor.attempt(UncarriedGrammar.matched(OffsetRotateProperty.matches))
        {
          rotate = matched
        } else {
          break
        }
      }
    }
    guard position != nil || path != nil else { return nil }
    var anchor: SpecifiedValue?
    if cursor.consumeDelimiter("/") {
      guard let parsed = OffsetAnchorProperty.parse(&cursor) else { return nil }
      anchor = parsed
    }
    return [position, path, distance, rotate, anchor].map {
      $0.map(DeclaredValue.specified) ?? .cssWide(.initial)
    }
  }
}
