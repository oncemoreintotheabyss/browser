extension SpecifiedLength {
  /// A calculation of type `<length>` or `<length-percentage>`, reduced to a
  /// sum of units and a percentage as far as it is linear (CSS Values 4,
  /// section 10.10.1, simplifies sums and products the same way). Each
  /// remaining part is resolved to pixels now when it holds only absolute
  /// units, and kept in `calculations` otherwise. Nil when a percentage is
  /// inside a part that is not linear, which only layout could resolve.
  init?(calculation node: CalculationNode) {
    guard let linear = Self.linear(node) else { return nil }
    self = linear
  }

  private static func linear(_ node: CalculationNode) -> Self? {
    switch node {
    case .length(let value, let unit):
      return Self(value, unit)
    case .percentage(let value):
      return .percent(value)
    case .sum(let nodes):
      var sum = Self()
      for node in nodes {
        guard let part = linear(node) else { return nil }
        sum += part
      }
      return sum
    case .negate(let node):
      return linear(node).map { $0 * -1 }
    case .product(let factors):
      return linearProduct(factors) ?? opaque(node)
    default:
      return opaque(node)
    }
  }

  /// A product of one length and any number of factors without lengths or
  /// percentages, which evaluate now to a number.
  private static func linearProduct(_ factors: [CalculationNode]) -> Self? {
    let numeric = CalculationEvaluator(pixelsPerUnit: { _ in nil })
    var factor = 1.0
    var variable: CalculationNode?
    for node in factors {
      if let value = numeric.evaluate(node) {
        factor *= value
      } else if variable == nil, !Self.isInverse(node) {
        variable = node
      } else {
        return nil
      }
    }
    guard let variable, let length = linear(variable) else { return nil }
    return length * factor
  }

  private static func isInverse(_ node: CalculationNode) -> Bool {
    if case .invert = node { true } else { false }
  }

  /// A part that is not linear: pixels now, or kept for computed-value time.
  private static func opaque(_ node: CalculationNode) -> Self? {
    guard !node.containsPercentage else { return nil }
    if let pixels = CalculationEvaluator.parseTime.evaluate(node) {
      return Self(pixels, .pixels)
    }
    var length = Self()
    length.calculations = [node]
    return length
  }
}
