import CSSParser

/// A math function as a specified value: its calculation tree simplified
/// (`CalculationSimplification`) and serialized as CSS Values 4, section
/// 10.13, says. `clamp(1px, 2px, 3px)` is `calc(2px)`, `calc(1vh + 2px +
/// 3%)` is `calc(3% + 2px + 1vh)`, and `calc(1 * NaN)` is `calc(NaN)`.
///
/// https://drafts.csswg.org/css-values-4/#calc-serialize
public enum MathFunctionSerialization {
  /// The serialization of `value`, or nil when it is not a valid math
  /// function or holds a part this cannot write (the trigonometric
  /// functions of a relative length).
  public static func specifiedValue(of value: CSSComponentValue) -> String? {
    guard case .function(let function) = value else { return nil }
    let parsed =
      CalculationParser(percentagesResolveAgainst: nil).parseFunction(function)
      ?? CalculationParser(percentagesResolveAgainst: .length).parseFunction(function)
    guard let parsed else { return nil }
    return mathFunction(CalculationSimplification.simplify(parsed.node))
  }

  /// Whether `values` hold, at any depth, a math function that simplifies to one value, such as
  /// `calc(10px)`: its parsed value is that value alone, which is written without the `calc()`
  /// CSSOM keeps.
  static func holdsOneValueCalculation(_ values: [CSSComponentValue]) -> Bool {
    values.contains { value in
      guard case .function(let function) = value else { return false }
      guard CalculationParser.isMathFunction(function.name) else {
        return holdsOneValueCalculation(function.value)
      }
      let parsed =
        CalculationParser(percentagesResolveAgainst: nil).parseFunction(function)
        ?? CalculationParser(percentagesResolveAgainst: .length).parseFunction(function)
      guard let parsed else { return false }
      return CalculationSimplification.unit(of: CalculationSimplification.simplify(parsed.node))
        != nil
    }
  }

  /// A sum of terms, such as a length's units and percentage, simplified and serialized as a
  /// `calc()`; nil when it holds a part this cannot write.
  static func specifiedValue(ofSum terms: [CalculationNode]) -> String? {
    mathFunction(CalculationSimplification.simplify(.sum(terms)))
  }

  /// "Serialize a math function" whose tree is `root`.
  private static func mathFunction(_ root: CalculationNode) -> String? {
    if let unit = CalculationSimplification.unit(of: root),
      let value = CalculationSimplification.value(of: root)
    {
      guard value.isFinite else {
        let keyword = value.isNaN ? "NaN" : value < 0 ? "-infinity" : "infinity"
        return "calc(\(keyword)\(unit.isEmpty ? "" : " * 1\(unit)"))"
      }
      return "calc(\(numeric(root)))"
    }
    switch root {
    case .sum, .product, .negate, .invert:
      return tree(root, isTopLevel: true).map { "calc(\($0))" }
    default:
      return tree(root, isTopLevel: false)
    }
  }

  /// "Serialize a calculation tree", without the parentheses of a sum or
  /// product at the top of `calc()`.
  private static func tree(_ node: CalculationNode, isTopLevel: Bool) -> String? {
    if CalculationSimplification.unit(of: node) != nil {
      guard let value = CalculationSimplification.value(of: node), value.isFinite else {
        return nil
      }
      return numeric(node)
    }
    switch node {
    case .sum(let terms): return sum(terms).map { isTopLevel ? $0 : "(\($0))" }
    case .product(let factors): return product(factors).map { isTopLevel ? $0 : "(\($0))" }
    case .negate(let child): return tree(child, isTopLevel: false).map { "(-1 * \($0))" }
    case .invert(let child): return tree(child, isTopLevel: false).map { "(1 / \($0))" }
    default: return function(node)
    }
  }

  /// A math function other than `calc()`, its children as its arguments.
  private static func function(_ node: CalculationNode) -> String? {
    switch node {
    case .minimum(let children): return call("min", children)
    case .maximum(let children): return call("max", children)
    case .hypot(let children): return call("hypot", children)
    case .clamp(let minimum, let value, let maximum):
      let arguments = [minimum, value, maximum].map { $0.map { tree($0, isTopLevel: true) } }
      guard !arguments.contains(where: { $0 == .some(nil) }) else { return nil }
      return "clamp(\(arguments.map { $0.flatMap(\.self) ?? "none" }.joined(separator: ", ")))"
    case .round(let strategy, let value, let step):
      let prefix = strategy == .nearest ? [] : [strategy.rawValue]
      return list([value, step]).map { "round(\((prefix + $0).joined(separator: ", ")))" }
    case .progress(let value, let start, let end, let isClamped):
      return list([value, start, end]).map { arguments in
        "progress(\(isClamped ? "" : "no-clamp ")\(arguments.joined(separator: ", ")))"
      }
    case .modulo(let value, let step): return call("mod", [value, step])
    case .remainder(let value, let step): return call("rem", [value, step])
    case .unary(let function, let child) where [.abs, .exp, .sign, .sqrt].contains(function):
      return call(function.rawValue, [child])
    default: return nil
    }
  }

  private static func call(_ name: String, _ arguments: [CalculationNode]) -> String? {
    list(arguments).map { "\(name)(\($0.joined(separator: ", ")))" }
  }

  private static func list(_ nodes: [CalculationNode]) -> [String]? {
    var texts: [String] = []
    for node in nodes {
      guard let text = tree(node, isTopLevel: true) else { return nil }
      texts.append(text)
    }
    return texts
  }

  /// A sum's terms in order: numbers, percentages, dimensions by unit, then
  /// the rest; a negated or negative term after a minus.
  private static func sum(_ terms: [CalculationNode]) -> String? {
    var text = ""
    for (position, term) in sorted(terms).enumerated() {
      var subtracted = term
      var isSubtraction = false
      if case .negate(let child) = term {
        (subtracted, isSubtraction) = (child, true)
      } else if let value = CalculationSimplification.value(of: term), value < 0 {
        (subtracted, isSubtraction) = (CalculationSimplification.numeric(-value, like: term), true)
      }
      if position == 0 {
        guard let first = tree(term, isTopLevel: false) else { return nil }
        text = first
        continue
      }
      guard let operand = tree(subtracted, isTopLevel: false) else { return nil }
      text += (isSubtraction ? " - " : " + ") + operand
    }
    return text
  }

  private static func sorted(_ terms: [CalculationNode]) -> [CalculationNode] {
    func key(_ node: CalculationNode) -> (Int, String) {
      switch CalculationSimplification.unit(of: node) {
      case "": (0, "")
      case "%": (1, "")
      case let unit?: (2, unit)
      case nil: (3, "")
      }
    }
    return terms.enumerated().sorted { first, second in
      (key(first.element).0, key(first.element).1, first.offset)
        < (key(second.element).0, key(second.element).1, second.offset)
    }.map(\.element)
  }

  /// A product's factors, an inverted one after a slash.
  private static func product(_ factors: [CalculationNode]) -> String? {
    var text = ""
    for (position, factor) in factors.enumerated() {
      var operand = factor
      var isDivision = false
      if position > 0, case .invert(let child) = factor { (operand, isDivision) = (child, true) }
      guard let written = tree(operand, isTopLevel: false) else { return nil }
      text += position == 0 ? written : (isDivision ? " / " : " * ") + written
    }
    return text
  }

  /// A numeric value as CSS writes it.
  private static func numeric(_ node: CalculationNode) -> String {
    let value = CalculationSimplification.value(of: node) ?? 0
    let number = ComputedValueSerialization.number(value)
    switch node {
    case .percentage: return number + "%"
    case .length(_, let unit): return number + (unit.pixelsPerUnit == nil ? unit.rawValue : "px")
    case .dimension(_, let unit): return number + unit.rawValue
    default: return number
    }
  }
}
