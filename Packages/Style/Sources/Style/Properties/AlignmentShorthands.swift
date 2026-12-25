import StyleOutput

/// `place-content`, `place-items`, and `place-self`: CSS Box Alignment 3, sections 5.3, 6.3,
/// and 6.4. Each is `<align> <justify>?`, read by the two longhands' own grammars.
enum AlignmentShorthands {
  static let placeContent = place(FlexProperties.alignContent, FlexProperties.justifyContent)

  static let placeItems = place(FlexProperties.alignItems, GridProperties.justifyItems)

  static let placeSelf = place(FlexProperties.alignSelf, GridProperties.justifySelf)

  /// The first value sets the align longhand; the second, or the first again when left out
  /// ("If the second value is omitted, the first is used for both"), the justify longhand,
  /// so a single value both grammars do not accept is invalid.
  private static func place(
    _ align: PropertyDefinition,
    _ justify: PropertyDefinition
  ) -> PropertyDefinition {
    PropertyDefinition(longhands: align.longhands + justify.longhands) { cursor in
      let start = cursor
      guard let alignValues = align.parse(&cursor) else { return nil }
      var rest = cursor.isAtEnd ? start : cursor
      guard let justifyValues = justify.parse(&rest), rest.isAtEnd else { return nil }
      cursor = rest
      return alignValues + justifyValues
    }
  }
}
