import StyleOutput

/// `overflow-clip-margin` and its longhands, physical and flow-relative:
/// where what overflows a box is cut off.
/// [CSS Overflow 4, section 3.2](https://drafts.csswg.org/css-overflow-4/#overflow-clip-margin).
/// Each is `<visual-box> || <length>`, initially `0px`, not inherited; the
/// shorthands take one value and give it to all their longhands.
enum OverflowClipMarginProperties {
  static let overflowClipMargin = shorthand(
    [
      .overflowClipMarginTop, .overflowClipMarginRight, .overflowClipMarginBottom,
      .overflowClipMarginLeft,
    ].map(PropertyID.physical))

  static let overflowClipMarginBlock = shorthand([
    .logical(.overflowClipMargin(.blockStart)), .logical(.overflowClipMargin(.blockEnd)),
  ])

  static let overflowClipMarginInline = shorthand([
    .logical(.overflowClipMargin(.inlineStart)), .logical(.overflowClipMargin(.inlineEnd)),
  ])

  /// The longhand of a physical side.
  static func physical(_ property: StyleProperty) -> PropertyDefinition {
    .longhand(property, value)
  }

  /// The longhand of a flow-relative side.
  static func logical(_ side: LogicalSide) -> PropertyDefinition {
    .logical(.overflowClipMargin(side), value)
  }

  private static func shorthand(_ longhands: [PropertyID]) -> PropertyDefinition {
    PropertyDefinition(longhands: longhands) { cursor in
      value(&cursor).map { Array(repeating: .specified($0), count: longhands.count) }
    }
  }

  /// `<visual-box> || <length>`, as the box and then the length. A box left
  /// out "defaults to padding-box", and a length "to zero".
  private static func value(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    var box: String?
    var offset: SpecifiedLength?
    while !cursor.isAtEnd {
      if box == nil, let keyword = cursor.nextKeyword, BackgroundBox(rawValue: keyword) != nil {
        _ = cursor.consume()
        box = keyword
      } else if offset == nil, let length = cursor.consumeLength(allowsPercentage: false) {
        offset = length
      } else {
        return nil
      }
    }
    guard box != nil || offset != nil else { return nil }
    let parts: [SpecifiedValue] = [
      .keyword(box ?? BackgroundBox.paddingBox.rawValue), .length(offset ?? .zero),
    ]
    return .list(parts)
  }
}
