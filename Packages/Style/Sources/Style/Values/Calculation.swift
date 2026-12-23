import CSSParser

/// Math functions where a value of one type is expected: CSS Values 4,
/// section 10.
///
/// A math function is parsed into a calculation tree and type-checked
/// (`CalculationParser`), then resolved as far as parse time allows: to a
/// number, an angle, or a `SpecifiedLength`, whose sum of units is what a
/// linear calculation reduces to and whose `calculations` hold the rest.
enum Calculation {
  /// Whether `name` is a math function.
  static func isCalculation(_ name: String) -> Bool {
    CalculationParser.isMathFunction(name)
  }

  /// `<length>`, or `<length-percentage>` when `allowsPercentage`.
  static func length(_ function: CSSFunction, allowsPercentage: Bool) -> SpecifiedLength? {
    let parser = CalculationParser(percentagesResolveAgainst: allowsPercentage ? .length : nil)
    guard let parsed = parser.parseFunction(function),
      parsed.type.category == .dimension(.length),
      allowsPercentage || !parsed.node.containsPercentage
    else { return nil }
    return SpecifiedLength(calculation: parsed.node)
  }

  /// `<number>`, resolved now: a number that depends on a relative length
  /// (`calc(1em / 1px)`) is not supported. Censored as a top-level
  /// calculation.
  static func number(_ function: CSSFunction) -> Double? {
    let parser = CalculationParser(percentagesResolveAgainst: nil)
    guard let parsed = parser.parseFunction(function), parsed.type.category == .number,
      let value = CalculationEvaluator.parseTime.evaluate(parsed.node)
    else { return nil }
    return CalculationEvaluator.censored(value)
  }

  /// `<angle>` in degrees, resolved now.
  static func angle(_ function: CSSFunction) -> Double? {
    let parser = CalculationParser(percentagesResolveAgainst: nil)
    guard let parsed = parser.parseFunction(function),
      parsed.type.category == .dimension(.angle),
      let value = CalculationEvaluator.parseTime.evaluate(parsed.node)
    else { return nil }
    return CalculationEvaluator.censored(value)
  }

  /// `<time>` in seconds, resolved now.
  static func time(_ function: CSSFunction) -> Double? {
    let parser = CalculationParser(percentagesResolveAgainst: nil)
    guard let parsed = parser.parseFunction(function),
      parsed.type.category == .dimension(.time),
      let value = CalculationEvaluator.parseTime.evaluate(parsed.node)
    else { return nil }
    return CalculationEvaluator.censored(value)
  }

  /// A number, a percentage that stands for itself, or an angle, resolved
  /// now, as the arguments of color functions take them. `keywords` are
  /// the channel keywords of relative color syntax.
  static func component(_ function: CSSFunction, keywords: [String: Double] = [:])
    -> ColorFunction.Component?
  {
    let parser = CalculationParser(percentagesResolveAgainst: nil, keywords: keywords)
    var evaluator = CalculationEvaluator.parseTime
    evaluator.percentages = .themselves
    guard let parsed = parser.parseFunction(function),
      let category = parsed.type.category,
      let raw = evaluator.evaluate(parsed.node)
    else { return nil }
    let value = CalculationEvaluator.censored(raw)
    switch category {
    case .number: return .number(value)
    case .percentage: return .percentage(value)
    case .dimension(.angle): return .angle(value)
    case .dimension: return nil
    }
  }
}
