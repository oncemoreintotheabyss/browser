import StyleOutput

/// `border-top-left-radius` and the other corners, and the `border-radius`
/// shorthand: CSS Backgrounds 3, sections 5.1 and 5.2.
///
/// The flow-relative corners (`border-start-start-radius` and the rest) are
/// not supported yet.
enum BorderRadiusProperties {
  /// The four corners, in the shorthand's order: top-left, top-right,
  /// bottom-right, bottom-left.
  static let corners: [StyleProperty] = [
    .borderTopLeftRadius, .borderTopRightRadius, .borderBottomRightRadius,
    .borderBottomLeftRadius,
  ]

  static func corner(_ property: StyleProperty) -> PropertyDefinition {
    .longhand(property, radius)
  }

  /// `border-radius: <length-percentage [0,∞]>{1,4} [ / <length-percentage [0,∞]>{1,4} ]?`.
  /// "If values are given before and after the slash, then the values
  /// before the slash set the horizontal radius and the values after the
  /// slash set the vertical radius. If there is no slash, then the values
  /// set both radii equally." Each list is spread over the corners as
  /// `margin` spreads over the sides, from the top-left.
  static let borderRadius = PropertyDefinition(
    longhands: corners.map(PropertyID.physical), parse: shorthand)

  /// `<length-percentage [0,∞]>{1,2}`: one value for a circular corner.
  static func radius(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    guard let horizontal = cursor.consumeLength(allowsPercentage: true, range: .nonNegative)
    else { return nil }
    guard let vertical = cursor.consumeLength(allowsPercentage: true, range: .nonNegative) else {
      return .length(horizontal)
    }
    return .lengthPair(horizontal, vertical)
  }

  /// The corners' values, top-left first, when the rest of `cursor` is a
  /// `border-radius`; basic shapes' `round` takes one too.
  static func shorthand(_ cursor: inout ValueCursor) -> [DeclaredValue]? {
    guard let horizontal = lengths(&cursor) else { return nil }
    var vertical = horizontal
    if cursor.consumeDelimiter("/") {
      guard let after = lengths(&cursor) else { return nil }
      vertical = after
    }
    guard cursor.isAtEnd else { return nil }
    return (0..<4).map { corner in
      let pair = (horizontal[corner], vertical[corner])
      return .specified(pair.0 == pair.1 ? .length(pair.0) : .lengthPair(pair.0, pair.1))
    }
  }

  /// One to four lengths, spread over the four corners: one for all, two
  /// for opposite pairs, three with the bottom-left as the top-right.
  private static func lengths(_ cursor: inout ValueCursor) -> [SpecifiedLength]? {
    var values: [SpecifiedLength] = []
    while values.count < 4,
      let length = cursor.consumeLength(allowsPercentage: true, range: .nonNegative)
    {
      values.append(length)
    }
    switch values.count {
    case 1: return Array(repeating: values[0], count: 4)
    case 2: return [values[0], values[1], values[0], values[1]]
    case 3: return [values[0], values[1], values[2], values[1]]
    case 4: return values
    default: return nil
    }
  }
}
