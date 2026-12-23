import StyleOutput

/// `transform` (CSS Transforms 1, section 8) and the individual transform
/// properties of CSS Transforms 2, section 5.
enum TransformProperties {
  /// `none | <transform-list>`.
  static let transform = PropertyDefinition.longhand(.transform) { cursor in
    TransformFunctionGrammar.transformList(&cursor).map { .transform($0) }
  }

  /// `none | [ <number> | <percentage> ]{1,3}`, a percentage as the number
  /// it is a hundredth of. One factor scales x and y; z is 1 unless given.
  static let scale = PropertyDefinition.longhand(.scale) { cursor in
    if cursor.consumeKeyword("none") { return .scale(.none) }
    var factors: [Double] = []
    while factors.count < 3, let factor = consumeFactor(&cursor) {
      factors.append(factor)
    }
    guard let first = factors.first else { return nil }
    let second = factors.count > 1 ? factors[1] : first
    let third = factors.count > 2 ? factors[2] : 1
    return .scale(.factors(scaleX: first, scaleY: second, scaleZ: third))
  }

  private static func consumeFactor(_ cursor: inout ValueCursor) -> Double? {
    if let percent = cursor.consumePercentage() { return percent / 100 }
    return cursor.consumeNumber()
  }
}
