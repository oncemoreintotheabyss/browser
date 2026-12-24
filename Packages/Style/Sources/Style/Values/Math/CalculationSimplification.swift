/// "Simplify a calculation tree": CSS Values 4, section 10.10.1, with what
/// a specified value knows. Absolute lengths convert to pixels; a part
/// whose leaves share one unit (or have none) is computed to one numeric
/// value of its type; sums combine their terms of the same unit, products
/// their numbers, and `min()` and `max()` their arguments of the same unit.
/// Relative lengths are never resolved, and percentages never against
/// anything.
///
/// https://drafts.csswg.org/css-values-4/#calc-simplification
enum CalculationSimplification {
  static func simplify(_ node: CalculationNode) -> CalculationNode {
    if let computed = computed(node) { return computed }
    switch node {
    case .sum(let children): return sum(children.map(simplify))
    case .product(let children): return product(children.map(simplify))
    case .negate(let child): return negate(simplify(child))
    case .invert(let child): return invert(simplify(child))
    case .minimum(let children): return .minimum(combined(children.map(simplify), keep: <))
    case .maximum(let children): return .maximum(combined(children.map(simplify), keep: >))
    case .clamp(let minimum, let value, let maximum):
      return clamp(
        minimum: minimum.map(simplify), value: simplify(value), maximum: maximum.map(simplify))
    case .round(let strategy, let value, let step):
      return .round(strategy, simplify(value), simplify(step))
    case .modulo(let value, let step): return .modulo(simplify(value), simplify(step))
    case .remainder(let value, let step): return .remainder(simplify(value), simplify(step))
    case .hypot(let children): return .hypot(children.map(simplify))
    case .progress(let value, let start, let end, let isClamped):
      return .progress(
        value: simplify(value), start: simplify(start), end: simplify(end), isClamped: isClamped)
    case .unary(let function, let child): return .unary(function, simplify(child))
    case .binary(let function, let first, let second):
      return .binary(function, simplify(first), simplify(second))
    case .number, .length, .dimension, .percentage: return node
    }
  }

  /// `clamp()` with a bound of `none` is `min()` or `max()` of the other
  /// two, and with both its value alone, as web-platform-tests'
  /// `clamp-partial-serialize.tentative.html` serializes it.
  private static func clamp(
    minimum: CalculationNode?, value: CalculationNode, maximum: CalculationNode?
  ) -> CalculationNode {
    switch (minimum, maximum) {
    case (nil, nil): value
    case (nil, let maximum?): .minimum(combined([value, maximum], keep: <))
    case (let minimum?, nil): .maximum(combined([minimum, value], keep: >))
    case (let minimum?, let maximum?): .clamp(minimum: minimum, value: value, maximum: maximum)
    }
  }

  /// A numeric value's unit as it is written ("" for a number, "%" for a
  /// percentage), absolute lengths counting as pixels; nil for an operator.
  static func unit(of node: CalculationNode) -> String? {
    switch node {
    case .number: ""
    case .percentage: "%"
    case .length(_, let unit): unit.pixelsPerUnit == nil ? unit.rawValue : "px"
    case .dimension(_, let unit): unit.rawValue
    default: nil
    }
  }

  /// The numeric value's value, in pixels for an absolute length.
  static func value(of node: CalculationNode) -> Double? {
    switch node {
    case .number(let value), .percentage(let value), .dimension(let value, _): value
    case .length(let value, let unit): value * (unit.pixelsPerUnit ?? 1)
    default: nil
    }
  }

  /// `node` as one numeric value, when every leaf under it has the same
  /// unit or none and its type is one a math function can have.
  private static func computed(_ node: CalculationNode) -> CalculationNode? {
    var units: Set<String> = []
    collectUnits(of: node, into: &units)
    guard units.count <= 1, let category = CalculationTyping.type(of: node)?.category else {
      return nil
    }
    let shared = units.first
    let evaluator = CalculationEvaluator(
      pixelsPerUnit: { $0.pixelsPerUnit ?? ($0.rawValue == shared ? 1 : nil) },
      percentages: .themselves)
    guard let value = evaluator.evaluate(node) else { return nil }
    switch category {
    case .number: return .number(value)
    case .percentage: return .percentage(value)
    case .dimension(.length):
      return .length(value, shared.flatMap { LengthUnit(rawValue: $0) } ?? .pixels)
    case .dimension(let base):
      return DimensionUnit.canonicalUnit(of: base).map { .dimension(value, $0) }
    }
  }

  private static func collectUnits(of node: CalculationNode, into units: inout Set<String>) {
    if let unit = unit(of: node) {
      if !unit.isEmpty { units.insert(unit) }
      return
    }
    for child in node.children { collectUnits(of: child, into: &units) }
  }

  /// A sum: nested sums flattened, terms of the same unit added.
  private static func sum(_ children: [CalculationNode]) -> CalculationNode {
    var terms: [CalculationNode] = []
    for child in children.flatMap(sumTerms) {
      if let unit = unit(of: child), let value = value(of: child),
        let index = terms.firstIndex(where: { Self.unit(of: $0) == unit }),
        let sofar = Self.value(of: terms[index])
      {
        terms[index] = numeric(sofar + value, like: child)
      } else {
        terms.append(child)
      }
    }
    return terms.count == 1 ? terms[0] : .sum(terms)
  }

  private static func sumTerms(_ node: CalculationNode) -> [CalculationNode] {
    if case .sum(let terms) = node { return terms }
    return [node]
  }

  /// A product: nested products flattened, its numbers multiplied into
  /// one, first; a number times a sum of numeric values distributed.
  private static func product(_ children: [CalculationNode]) -> CalculationNode {
    var factors: [CalculationNode] = []
    var number: Double?
    for child in children.flatMap(productFactors) {
      if case .number(let value) = child {
        number = (number ?? 1) * value
      } else {
        factors.append(child)
      }
    }
    if let number {
      if factors.count == 1, case .sum(let terms) = factors[0],
        terms.allSatisfy({ value(of: $0) != nil })
      {
        return .sum(terms.map { numeric(value(of: $0)! * number, like: $0) })
      }
      factors.insert(.number(number), at: 0)
    }
    return factors.count == 1 ? factors[0] : .product(factors)
  }

  private static func productFactors(_ node: CalculationNode) -> [CalculationNode] {
    if case .product(let factors) = node { return factors }
    return [node]
  }

  /// A negation: of a numeric value, that value negated; of a negation,
  /// what it negates; of a sum, a sum of each term negated.
  private static func negate(_ child: CalculationNode) -> CalculationNode {
    if case .negate(let inner) = child { return inner }
    if case .sum(let terms) = child { return .sum(terms.map(negate)) }
    guard let value = value(of: child) else { return .negate(child) }
    return numeric(0 - value, like: child)
  }

  private static func invert(_ child: CalculationNode) -> CalculationNode {
    if case .invert(let inner) = child { return inner }
    if case .number(let value) = child { return .number(1 / value) }
    return .invert(child)
  }

  /// The arguments of `min()` or `max()`, those of the same unit combined
  /// into the one `keep` prefers, in place of the first of them.
  private static func combined(
    _ children: [CalculationNode], keep: (Double, Double) -> Bool
  ) -> [CalculationNode] {
    var arguments: [CalculationNode] = []
    for child in children {
      if let unit = unit(of: child), let value = value(of: child),
        let index = arguments.firstIndex(where: { Self.unit(of: $0) == unit }),
        let sofar = Self.value(of: arguments[index])
      {
        if value.isNaN || keep(value, sofar) { arguments[index] = child }
      } else {
        arguments.append(child)
      }
    }
    return arguments
  }

  /// A numeric value of `value` in the unit of `node`, absolute lengths in
  /// pixels.
  static func numeric(_ value: Double, like node: CalculationNode) -> CalculationNode {
    switch node {
    case .percentage: .percentage(value)
    case .length(_, let unit): .length(value, unit.pixelsPerUnit == nil ? unit : .pixels)
    case .dimension(_, let unit): .dimension(value, unit)
    default: .number(value)
    }
  }
}
