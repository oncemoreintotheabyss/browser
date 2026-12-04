import StyleOutput

/// Border widths, styles, and colors, and their shorthands: CSS Backgrounds
/// 3, sections 3.1 to 3.4, and CSS Logical Properties 1, section 4.5.
///
/// `border-image` and `border-radius` are not supported; `border` does not
/// reset `border-image`, which nothing here reads.
enum BorderProperties {
  /// The three longhands of one side, in the order width, style, color.
  static func longhands(_ side: PhysicalSide) -> [PropertyID] {
    [.physical(side.borderWidth), .physical(side.borderStyle), .physical(side.borderColor)]
  }

  static func logicalLonghands(_ side: LogicalSide) -> [PropertyID] {
    [.logical(.borderWidth(side)), .logical(.borderStyle(side)), .logical(.borderColor(side))]
  }

  /// `<line-width> || <line-style> || <color>`: each part at most once, in
  /// any order, at least one. "Omitted values are set to their initial
  /// values" (section 3.4).
  static func line(_ cursor: inout ValueCursor) -> [DeclaredValue]? {
    var width: SpecifiedValue?
    var style: SpecifiedValue?
    var color: SpecifiedValue?
    while !cursor.isAtEnd {
      if width == nil, let value = cursor.attempt(ValueGrammar.lineWidth) {
        width = value
      } else if style == nil, let value = cursor.attempt(ValueGrammar.lineStyle) {
        style = value
      } else if color == nil, let value = cursor.attempt(ValueGrammar.color) {
        color = value
      } else {
        return nil
      }
    }
    guard width != nil || style != nil || color != nil else { return nil }
    return [width, style, color].map { $0.map(DeclaredValue.specified) ?? .cssWide(.initial) }
  }

  /// `border-top` and the other sides.
  static func side(_ side: PhysicalSide) -> PropertyDefinition {
    PropertyDefinition(longhands: longhands(side), parse: line)
  }

  /// `border-block-start` and the other flow-relative sides.
  static func logicalSide(_ side: LogicalSide) -> PropertyDefinition {
    PropertyDefinition(longhands: logicalLonghands(side), parse: line)
  }

  /// `border`: the same line on all four sides.
  static let border = repeated(PhysicalSide.allCases.map(longhands), parse: line)

  /// `border-block` and `border-inline`: the same line on both sides of an
  /// axis (CSS Logical Properties 1, section 4.5).
  static func axis(_ start: LogicalSide, _ end: LogicalSide) -> PropertyDefinition {
    repeated([logicalLonghands(start), logicalLonghands(end)], parse: line)
  }

  /// A shorthand that gives each group of longhands the same values.
  private static func repeated(
    _ groups: [[PropertyID]],
    parse: @escaping PropertyDefinition.Parse
  ) -> PropertyDefinition {
    PropertyDefinition(longhands: groups.flatMap(\.self)) { cursor in
      guard let values = parse(&cursor) else { return nil }
      return Array(Array(repeating: values, count: groups.count).joined())
    }
  }

  static let borderColor = PropertyDefinition.sides(
    .borderTopColor, .borderRightColor, .borderBottomColor, .borderLeftColor,
    ValueGrammar.color)
  static let borderStyle = PropertyDefinition.sides(
    .borderTopStyle, .borderRightStyle, .borderBottomStyle, .borderLeftStyle,
    ValueGrammar.lineStyle)
  static let borderWidth = PropertyDefinition.sides(
    .borderTopWidth, .borderRightWidth, .borderBottomWidth, .borderLeftWidth,
    ValueGrammar.lineWidth)
}
