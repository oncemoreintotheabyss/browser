/// Evaluates a calculation tree to one number in canonical units: CSS
/// Values 4, sections 10.1 to 10.6, with the IEEE-754 semantics of
/// section 10.9.2 (signed zeros, infinities, and NaN inside the tree).
struct CalculationEvaluator {
  /// How percentages evaluate.
  enum Percentages {
    /// They cannot be resolved here, which fails the evaluation.
    case unresolved
    /// They stand for themselves, as in `opacity`: 50% is 50.
    case themselves
    /// They are a percentage of this basis.
    case relativeTo(Double)
  }

  /// CSS pixels in one unit, or nil when it is not known here.
  var pixelsPerUnit: (LengthUnit) -> Double?
  var percentages: Percentages = .unresolved

  /// The relative units, while a declaration that needs them is parsed
  /// again at computed-value time; nil while parsing a stylesheet.
  @TaskLocal static var relativeLengths: LengthContext?

  /// An evaluator for parse time: the absolute units, and the relative
  /// ones when `relativeLengths` gives them.
  static var parseTime: Self {
    Self(pixelsPerUnit: { $0.pixelsPerUnit ?? relativeLengths?.pixels(per: $0) })
  }

  /// The tree's value, or nil when a unit or percentage cannot be resolved.
  func evaluate(_ node: CalculationNode) -> Double? {
    switch node {
    case .number(let value), .dimension(let value, _):
      return value
    case .length(let value, let unit):
      return pixelsPerUnit(unit).map { value * $0 }
    case .percentage(let value):
      return percentage(value)
    case .sum(let nodes):
      // Folded from the first value, so that 0⁻ + 0⁻ stays 0⁻.
      return values(nodes).flatMap { $0.dropFirst().reduce($0.first ?? 0, +) }
    case .product(let nodes):
      return values(nodes).flatMap { $0.dropFirst().reduce($0.first ?? 1, *) }
    case .negate(let node):
      return evaluate(node).map { -$0 }
    case .invert(let node):
      return evaluate(node).map { 1 / $0 }
    case .minimum(let nodes):
      return values(nodes)?.reduce(.infinity) { Self.lesser($0, $1) }
    case .maximum(let nodes):
      return values(nodes)?.reduce(-.infinity) { Self.greater($0, $1) }
    case .clamp(let minimum, let value, let maximum):
      return clamp(minimum: minimum, value: value, maximum: maximum)
    default:
      return evaluateFunction(node)
    }
  }

  private func evaluateFunction(_ node: CalculationNode) -> Double? {
    switch node {
    case .round(let strategy, let value, let step):
      guard let value = evaluate(value), let step = evaluate(step) else { return nil }
      return MathFunctions.round(strategy, value, step)
    case .modulo(let value, let step):
      guard let value = evaluate(value), let step = evaluate(step) else { return nil }
      return MathFunctions.modulus(value, step, isModulo: true)
    case .remainder(let value, let step):
      guard let value = evaluate(value), let step = evaluate(step) else { return nil }
      return MathFunctions.modulus(value, step, isModulo: false)
    case .hypot(let nodes):
      return values(nodes).map(MathFunctions.hypot)
    case .progress(let value, let start, let end, let isClamped):
      guard let value = evaluate(value), let start = evaluate(start), let end = evaluate(end)
      else { return nil }
      return MathFunctions.progress(value: value, start: start, end: end, isClamped: isClamped)
    case .unary(let function, let node):
      return evaluate(node).map { MathFunctions.unary(function, $0) }
    case .binary(let function, let first, let second):
      guard let first = evaluate(first), let second = evaluate(second) else { return nil }
      return MathFunctions.binary(function, first, second)
    default:
      return nil
    }
  }

  private func values(_ nodes: [CalculationNode]) -> [Double]? {
    var result: [Double] = []
    result.reserveCapacity(nodes.count)
    for node in nodes {
      guard let value = evaluate(node) else { return nil }
      result.append(value)
    }
    return result
  }

  private func percentage(_ value: Double) -> Double? {
    switch percentages {
    case .unresolved: nil
    case .themselves: value
    case .relativeTo(let basis): basis * value / 100
    }
  }

  /// `clamp(MIN, VAL, MAX)` is `max(MIN, min(VAL, MAX))` (section 10.2).
  private func clamp(
    minimum: CalculationNode?, value: CalculationNode, maximum: CalculationNode?
  ) -> Double? {
    guard var result = evaluate(value) else { return nil }
    if let maximum {
      guard let bound = evaluate(maximum) else { return nil }
      result = Self.lesser(result, bound)
    }
    if let minimum {
      guard let bound = evaluate(minimum) else { return nil }
      result = Self.greater(bound, result)
    }
    return result
  }

  /// The smaller value, with NaN infectious and 0⁻ less than 0⁺ (section
  /// 10.9.2).
  static func lesser(_ first: Double, _ second: Double) -> Double {
    if first.isNaN || second.isNaN { return .nan }
    if first == second { return first.sign == .minus ? first : second }
    return first < second ? first : second
  }

  /// The larger value, with NaN infectious and 0⁺ greater than 0⁻.
  static func greater(_ first: Double, _ second: Double) -> Double {
    if first.isNaN || second.isNaN { return .nan }
    if first == second { return first.sign == .plus ? first : second }
    return first > second ? first : second
  }

  /// A top-level calculation's value, censored (section 10.9.2): NaN is 0,
  /// a signed zero is 0, and an infinity is clamped to `limit`.
  static func censored(_ value: Double, limit: Double = .greatestFiniteMagnitude) -> Double {
    if value.isNaN || value == 0 { return 0 }
    return min(max(value, -limit), limit)
  }
}
