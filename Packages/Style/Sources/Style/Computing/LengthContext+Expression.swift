import StyleOutput

extension LengthContext {
  /// A `<length-percentage>` with a percentage inside a math function's
  /// part that is not linear: the lengths in pixels, the linear
  /// percentage, and each such part, summed, for layout to evaluate.
  func expression(of length: SpecifiedLength) -> LengthPercentage {
    // `pixels` leaves out the parts it cannot evaluate, which are the ones
    // with a percentage.
    let lengths = pixels(length)
    var parts: [CalculationExpression] = lengths == 0 ? [] : [.pixels(lengths)]
    if let percent = length.percentage { parts.append(.percentage(percent)) }
    parts += length.calculations.filter(\.containsPercentage).compactMap { expression($0) }
    return .expression(parts.count == 1 ? parts[0] : .sum(parts))
  }

  /// A calculation tree with every relative unit resolved and every part
  /// without a percentage evaluated, or nil when a percentage is under a
  /// function the expression cannot carry (`canCarryPercentages`).
  func expression(_ node: CalculationNode) -> CalculationExpression? {
    guard node.containsPercentage else {
      let evaluator = CalculationEvaluator(pixelsPerUnit: { pixels(per: $0) })
      guard let value = evaluator.evaluate(node) else { return nil }
      return node.containsLength ? .pixels(value) : .number(value)
    }
    let children = node.children.compactMap { expression($0) }
    guard children.count == node.children.count else { return nil }
    return expression(node, children: children)
  }

  private func expression(_ node: CalculationNode, children: [CalculationExpression])
    -> CalculationExpression?
  {
    switch node {
    case .percentage(let value): .percentage(value)
    case .sum: .sum(children)
    case .product: .product(children)
    case .negate: .negate(children[0])
    case .invert: .invert(children[0])
    case .minimum: .minimum(children)
    case .maximum: .maximum(children)
    case .hypot: .hypot(children)
    case .unary(.abs, _): .absolute(children[0])
    case .unary(.sign, _): .sign(children[0])
    case .round(let strategy, _, _):
      CalculationExpression.RoundingStrategy(rawValue: strategy.rawValue).map {
        .round($0, value: children[0], step: children[1])
      }
    case .modulo: .modulo(value: children[0], step: children[1])
    case .remainder: .remainder(value: children[0], step: children[1])
    case .clamp(let minimum, _, let maximum):
      .clamp(
        minimum: minimum == nil ? nil : children.first,
        value: children[minimum == nil ? 0 : 1],
        maximum: maximum == nil ? nil : children.last)
    default: nil
    }
  }
}
