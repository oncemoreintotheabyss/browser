import Style

/// Calculation trees as CSS-like text, for golden files.
enum CalculationDescription {
  static func text(_ node: CalculationNode) -> String {
    switch node {
    case .number(let value): ValueDescription.number(value)
    case .length(let value, let unit): ValueDescription.number(value) + unit.rawValue
    case .dimension(let value, _): ValueDescription.number(value)
    case .percentage(let value): ValueDescription.number(value) + "%"
    case .sum(let nodes): "(" + nodes.map(text).joined(separator: " + ") + ")"
    case .product(let nodes): "(" + nodes.map(text).joined(separator: " * ") + ")"
    case .negate(let node): "-" + text(node)
    case .invert(let node): "1/" + text(node)
    case .minimum(let nodes): call("min", nodes)
    case .maximum(let nodes): call("max", nodes)
    case .clamp(let minimum, let value, let maximum):
      "clamp(\(minimum.map(text) ?? "none"), \(text(value)), \(maximum.map(text) ?? "none"))"
    case .round(let strategy, let value, let step):
      "round(\(strategy.rawValue), \(text(value)), \(text(step)))"
    case .modulo(let value, let step): call("mod", [value, step])
    case .remainder(let value, let step): call("rem", [value, step])
    case .hypot(let nodes): call("hypot", nodes)
    case .unary(let function, let node): call(function.rawValue, [node])
    case .binary(let function, let first, let second): call(function.rawValue, [first, second])
    case .progress(let value, let start, let end, let isClamped):
      "progress(" + (isClamped ? "" : "no-clamp ")
        + [value, start, end].map(text).joined(separator: ", ") + ")"
    }
  }

  private static func call(_ name: String, _ nodes: [CalculationNode]) -> String {
    name + "(" + nodes.map(text).joined(separator: ", ") + ")"
  }
}
