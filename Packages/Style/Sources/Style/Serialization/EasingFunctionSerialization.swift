import StyleOutput

/// Easing functions as CSS Easing 2 serializes them: keywords as
/// keywords, `steps()` without its position when it is `end` or
/// `jump-end`, the default.
enum EasingFunctionSerialization {
  static func value(of functions: [EasingFunction]) -> String {
    functions.map(function).joined(separator: ", ")
  }

  private static func function(_ function: EasingFunction) -> String {
    switch function {
    case .cubicBezier(let points):
      let numbers = points.map(ComputedValueSerialization.number)
      return "cubic-bezier(" + numbers.joined(separator: ", ") + ")"
    case .steps(let count, .end), .steps(let count, .jumpEnd):
      return "steps(\(count))"
    case .steps(let count, let position):
      return "steps(\(count), \(position.rawValue))"
    default:
      return function.keyword ?? ""
    }
  }
}
