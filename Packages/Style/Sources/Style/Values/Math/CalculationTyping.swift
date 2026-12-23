/// The type of a calculation tree that is already built, as section 10.9
/// of CSS Values 4 types each node: what `CalculationParser` works out
/// while parsing, worked out again for any part of a tree. A percentage is
/// typed as itself.
enum CalculationTyping {
  static func type(of node: CalculationNode) -> CalculationType? {
    switch node {
    case .number: return .number
    case .percentage: return CalculationType(.percent)
    case .length: return CalculationType(.length)
    case .dimension(_, let unit): return CalculationType(base(of: unit))
    case .sum(let children), .minimum(let children), .maximum(let children),
      .hypot(let children):
      return consistent(children)
    case .product(let children):
      var type = CalculationType.number
      for child in children {
        guard let childType = Self.type(of: child),
          let product = CalculationType.multiplying(type, childType)
        else { return nil }
        type = product
      }
      return type
    case .negate(let child): return type(of: child)
    case .invert(let child): return type(of: child)?.inverted
    case .clamp(let minimum, let value, let maximum):
      return consistent([minimum, value, maximum].compactMap(\.self))
    case .round(_, let first, let second), .modulo(let first, let second),
      .remainder(let first, let second):
      return consistent([first, second])
    case .unary(let function, let child): return unaryType(function, child)
    case .binary(.atan2, let first, let second):
      return consistent([first, second]).map { _ in CalculationType(.angle) }
    case .binary(_, let first, let second):
      return consistent([first, second])
    case .progress(let value, let start, let end, _):
      return consistent([value, start, end]).flatMap {
        CalculationType.number.madeConsistent(with: $0)
      }
    }
  }

  private static func unaryType(_ function: CalculationNode.UnaryFunction, _ child: CalculationNode)
    -> CalculationType?
  {
    guard let type = type(of: child) else { return nil }
    switch function {
    case .abs: return type
    case .acos, .asin, .atan: return CalculationType(.angle)
    case .cos, .exp, .sign, .sin, .sqrt, .tan: return .number
    }
  }

  /// The children's types added together, or nil when they do not add.
  private static func consistent(_ children: [CalculationNode]) -> CalculationType? {
    var result: CalculationType?
    for child in children {
      guard let type = type(of: child) else { return nil }
      if let sofar = result {
        guard let sum = CalculationType.adding(sofar, type) else { return nil }
        result = sum
      } else {
        result = type
      }
    }
    return result
  }

  private static func base(of unit: CalculationNode.CanonicalUnit) -> CalculationType.BaseType {
    switch unit {
    case .degrees: .angle
    case .dotsPerPixel: .resolution
    case .flex: .flex
    case .hertz: .frequency
    case .seconds: .time
    }
  }
}
