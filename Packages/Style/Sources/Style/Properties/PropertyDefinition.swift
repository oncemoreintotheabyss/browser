import StyleOutput

/// How one property name is parsed: the longhands it sets, and a parser
/// that matches a value against its grammar and gives each longhand its
/// value.
///
/// A longhand has one longhand, itself. A shorthand sets all of its
/// longhands; the ones the value leaves out are set to their initial value,
/// as every shorthand's definition says.
struct PropertyDefinition: Sendable {
  typealias Parse = @Sendable (inout ValueCursor) -> [DeclaredValue]?

  let longhands: [PropertyID]
  let parse: Parse

  init(longhands: [PropertyID], parse: @escaping Parse) {
    self.longhands = longhands
    self.parse = parse
  }

  /// A longhand of `StyleOutput` whose grammar is `parse`.
  static func longhand(
    _ property: StyleProperty,
    _ parse: @escaping @Sendable (inout ValueCursor) -> SpecifiedValue?
  ) -> Self {
    Self(longhands: [.physical(property)]) { cursor in
      parse(&cursor).map { [.specified($0)] }
    }
  }

  /// A flow-relative longhand whose grammar is `parse`.
  static func logical(
    _ property: LogicalProperty,
    _ parse: @escaping @Sendable (inout ValueCursor) -> SpecifiedValue?
  ) -> Self {
    Self(longhands: [.logical(property)]) { cursor in
      parse(&cursor).map { [.specified($0)] }
    }
  }

  /// A longhand `StyleOutput` does not carry yet, whose grammar is `parse`.
  static func uncarried(
    _ property: UncarriedProperty,
    _ parse: @escaping @Sendable (inout ValueCursor) -> SpecifiedValue?
  ) -> Self {
    Self(longhands: [.uncarried(property)]) { cursor in
      parse(&cursor).map { [.specified($0)] }
    }
  }

  /// A longhand whose grammar is one of `keywords`.
  static func keyword(_ property: StyleProperty, _ keywords: Set<String>) -> Self {
    longhand(property) { cursor in
      guard let keyword = cursor.nextKeyword, keywords.contains(keyword) else { return nil }
      _ = cursor.consume()
      return .keyword(keyword)
    }
  }

  /// A shorthand that sets each longhand to the same value: `inset-block:
  /// 0` style pairs (CSS Logical Properties 1), with one or two values.
  static func pair(
    _ first: PropertyID,
    _ second: PropertyID,
    _ parse: @escaping @Sendable (inout ValueCursor) -> SpecifiedValue?
  ) -> Self {
    Self(longhands: [first, second]) { cursor in
      guard let start = parse(&cursor) else { return nil }
      let end = cursor.isAtEnd ? start : parse(&cursor)
      return end.map { [.specified(start), .specified($0)] }
    }
  }

  /// A shorthand for the four physical sides, top, right, bottom, left,
  /// with CSS's one-to-four value rule (CSS Box 4, section 3.2: "If there
  /// is only one component value, it applies to all sides. If there are
  /// two values, the top and bottom margins are set to the first value and
  /// the right and left margins are set to the second. If there are three
  /// values, the top is set to the first value, the left and right are set
  /// to the second, and the bottom is set to the third.")
  static func sides(
    _ top: StyleProperty,
    _ right: StyleProperty,
    _ bottom: StyleProperty,
    _ left: StyleProperty,
    _ parse: @escaping @Sendable (inout ValueCursor) -> SpecifiedValue?
  ) -> Self {
    sides([top, right, bottom, left].map(PropertyID.physical), parse)
  }

  /// A shorthand for four sides, `longhands` in the order top, right,
  /// bottom, left, with the same one-to-four value rule.
  static func sides(
    _ longhands: [PropertyID],
    _ parse: @escaping @Sendable (inout ValueCursor) -> SpecifiedValue?
  ) -> Self {
    Self(longhands: longhands) { cursor in
      var values: [SpecifiedValue] = []
      while values.count < 4, let value = cursor.attempt(parse) {
        values.append(value)
      }
      let sides: [SpecifiedValue]
      switch values.count {
      case 1: sides = [values[0], values[0], values[0], values[0]]
      case 2: sides = [values[0], values[1], values[0], values[1]]
      case 3: sides = [values[0], values[1], values[2], values[1]]
      case 4: sides = values
      default: return nil
      }
      return sides.map(DeclaredValue.specified)
    }
  }
}
