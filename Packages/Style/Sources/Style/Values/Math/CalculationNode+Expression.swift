extension CalculationNode {
  /// Whether every percentage in the tree is under functions that
  /// `StyleOutput.CalculationExpression` can carry to layout: sums,
  /// products, negation, inversion, `min()`, `max()`, `clamp()`, `round()`,
  /// `mod()`, `rem()`, `hypot()`, `abs()`, and `sign()`. A part without a
  /// percentage can be anything: it is evaluated when computed.
  var canCarryPercentages: Bool {
    guard containsPercentage else { return true }
    switch self {
    case .percentage, .sum, .product, .negate, .invert, .minimum, .maximum, .clamp, .round,
      .modulo, .remainder, .hypot, .unary(.abs, _), .unary(.sign, _):
      return children.allSatisfy(\.canCarryPercentages)
    default:
      return false
    }
  }

  /// Whether a length is anywhere in the tree.
  var containsLength: Bool {
    if case .length = self { return true }
    return children.contains(where: \.containsLength)
  }
}
