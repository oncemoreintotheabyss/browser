import CSSParser
import Infra
import StyleOutput

/// `<easing-function>` of CSS Easing 2, section 2, but `linear()` with
/// stops: a keyword, `cubic-bezier()`, or `steps()`.
enum EasingFunctionGrammar {
  static func easingFunction(_ cursor: inout ValueCursor) -> EasingFunction? {
    if let keyword = cursor.nextKeyword {
      let function: EasingFunction? =
        switch keyword {
        case "step-end": .steps(1, .end)
        case "step-start": .steps(1, .start)
        default: EasingFunction(keyword: keyword)
        }
      guard let function else { return nil }
      _ = cursor.consume()
      return function
    }
    guard case .function(let function) = cursor.next else { return nil }
    var arguments = ValueCursor(function.value)
    let parsed: EasingFunction?
    switch function.name.asciiLowercased() {
    case "cubic-bezier": parsed = cubicBezier(&arguments)
    case "steps": parsed = steps(&arguments)
    default: parsed = nil
    }
    guard let parsed, arguments.isAtEnd else { return nil }
    _ = cursor.consume()
    return parsed
  }

  /// `cubic-bezier(<number [0,1]>, <number>, <number [0,1]>, <number>)`
  /// (section 3): an x written outside [0, 1] is invalid, and a math
  /// function's is clamped.
  private static func cubicBezier(_ cursor: inout ValueCursor) -> EasingFunction? {
    var points: [Double] = []
    for index in 0..<4 {
      if index > 0, !cursor.consumeComma() { return nil }
      let isLiteral = if case .number = cursor.next?.tokenKind { true } else { false }
      guard let number = cursor.consumeNumber() else { return nil }
      guard index.isMultiple(of: 2) else {
        points.append(number)
        continue
      }
      if isLiteral, !(0...1).contains(number) { return nil }
      points.append(min(max(number, 0), 1))
    }
    return .cubicBezier(points)
  }

  /// `steps(<integer>, <step-position>?)` (section 4): at least one step,
  /// two for `jump-none`; a math function's count is clamped to that.
  private static func steps(_ cursor: inout ValueCursor) -> EasingFunction? {
    let isLiteral = if case .number = cursor.next?.tokenKind { true } else { false }
    guard let count = cursor.consumeInteger() else { return nil }
    var position = StepPosition.end
    if cursor.consumeComma() {
      guard let keyword = cursor.consumeKeyword(), let named = StepPosition(rawValue: keyword)
      else { return nil }
      position = named
    }
    let minimum = position == .jumpNone ? 2 : 1
    if count >= minimum { return .steps(count, position) }
    return isLiteral ? nil : .steps(minimum, position)
  }
}
