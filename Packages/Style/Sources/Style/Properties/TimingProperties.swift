import StyleOutput

/// The time-valued longhands of CSS Transitions 1, section 2, and CSS
/// Animations 1, section 3: comma-separated lists of times, one per
/// transition or animation. A duration may not be negative.
enum TimingProperties {
  /// `<time>#`.
  static let animationDelay = PropertyDefinition.longhand(.animationDelay) { cursor in
    times(&cursor, range: .all)
  }

  /// `<time [0s,∞]>#`.
  static let animationDuration = PropertyDefinition.longhand(.animationDuration) { cursor in
    times(&cursor, range: .nonNegative)
  }

  /// `<time>#`.
  static let transitionDelay = PropertyDefinition.longhand(.transitionDelay) { cursor in
    times(&cursor, range: .all)
  }

  /// `<time [0s,∞]>#`.
  static let transitionDuration = PropertyDefinition.longhand(.transitionDuration) { cursor in
    times(&cursor, range: .nonNegative)
  }

  /// `<easing-function>#`.
  static let animationTimingFunction = PropertyDefinition.longhand(.animationTimingFunction) {
    cursor in easingFunctions(&cursor)
  }

  /// `<easing-function>#`.
  static let transitionTimingFunction = PropertyDefinition.longhand(.transitionTimingFunction) {
    cursor in easingFunctions(&cursor)
  }

  private static func easingFunctions(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    var functions: [EasingFunction] = []
    repeat {
      guard let function = EasingFunctionGrammar.easingFunction(&cursor) else { return nil }
      functions.append(function)
    } while cursor.consumeComma()
    return .easingFunctions(functions)
  }

  private static func times(
    _ cursor: inout ValueCursor, range: ValueCursor.NumericRange
  ) -> SpecifiedValue? {
    var times: [Double] = []
    repeat {
      guard let time = cursor.consumeTime(range: range) else { return nil }
      times.append(time)
    } while cursor.consumeComma()
    return .times(times)
  }
}
