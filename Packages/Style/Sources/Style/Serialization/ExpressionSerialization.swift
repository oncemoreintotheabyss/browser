import StyleOutput

/// A `CalculationExpression` written back as CSS, for the readable dump:
/// each function by its CSS name, sums and products inside `calc()` where
/// they stand alone. Not CSSOM's serialization, which sorts and simplifies.
enum ExpressionSerialization {
  static func text(of expression: CalculationExpression, isTopLevel: Bool = false) -> String {
    switch expression {
    case .number(let value): return ComputedValueSerialization.number(value)
    case .pixels(let value): return ComputedValueSerialization.pixels(value)
    case .percentage(let value): return ComputedValueSerialization.number(value) + "%"
    case .sum(let nodes): return wrapped(list(nodes, separator: " + "), isTopLevel: isTopLevel)
    case .product(let nodes): return wrapped(list(nodes, separator: " * "), isTopLevel: isTopLevel)
    case .negate(let node): return wrapped("-1 * " + text(of: node), isTopLevel: isTopLevel)
    case .invert(let node): return wrapped("1 / " + text(of: node), isTopLevel: isTopLevel)
    case .minimum(let nodes): return "min(\(list(nodes)))"
    case .maximum(let nodes): return "max(\(list(nodes)))"
    case .hypot(let nodes): return "hypot(\(list(nodes)))"
    case .absolute(let node): return "abs(\(text(of: node)))"
    case .sign(let node): return "sign(\(text(of: node)))"
    case .clamp(let minimum, let value, let maximum):
      let bounds = [minimum, value, maximum].map { $0.map { text(of: $0) } ?? "none" }
      return "clamp(\(bounds.joined(separator: ", ")))"
    case .round(let strategy, let value, let step):
      return "round(\(strategy.rawValue), \(text(of: value)), \(text(of: step)))"
    case .modulo(let value, let step): return "mod(\(text(of: value)), \(text(of: step)))"
    case .remainder(let value, let step): return "rem(\(text(of: value)), \(text(of: step)))"
    }
  }

  private static func list(_ nodes: [CalculationExpression], separator: String = ", ") -> String {
    nodes.map { text(of: $0) }.joined(separator: separator)
  }

  /// `calc(…)` around an operator at the top, parentheses inside.
  private static func wrapped(_ text: String, isTopLevel: Bool) -> String {
    isTopLevel ? "calc(\(text))" : "(\(text))"
  }
}
