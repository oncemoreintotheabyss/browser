import CSSParser

/// The arguments and types of each math function: CSS Values 4, sections
/// 10.1 to 10.6, typed as section 10.9 says.
extension CalculationParser {
  private static let degreesPerRadian = 180 / Double.pi

  func parseFunction(named name: String, _ arguments: [[CSSComponentValue]]) -> Typed? {
    switch name {
    case "calc":
      return arguments.count == 1 ? parseSum(arguments[0]) : nil
    case "min", "max", "hypot":
      return parseList(named: name, arguments)
    case "clamp":
      return parseClamp(arguments)
    case "round":
      return parseRound(strategy: .nearest, arguments)
    case "mod", "rem":
      return parseModulus(isModulo: name == "mod", arguments)
    case "atan2":
      return parseArcTangent2(arguments)
    case "log":
      return parseLogarithm(arguments)
    case "pow":
      return parsePower(arguments)
    case "progress":
      return parseProgress(arguments)
    case "sibling-count", "sibling-index":
      return TreeCounting.value(of: name, arguments: arguments).map {
        Typed(node: .number($0), type: .number)
      }
    default:
      guard let function = CalculationNode.UnaryFunction(rawValue: name), arguments.count == 1,
        let argument = parseSum(arguments[0])
      else { return nil }
      return unary(function, argument)
    }
  }

  /// The arguments of `min()`, `max()`, and `hypot()`: one or more, of a
  /// consistent type, which is the result's type.
  private func parseList(named name: String, _ arguments: [[CSSComponentValue]]) -> Typed? {
    guard let (nodes, type) = consistent(arguments) else { return nil }
    switch name {
    case "min": return Typed(node: .minimum(nodes), type: type)
    case "max": return Typed(node: .maximum(nodes), type: type)
    default: return Typed(node: .hypot(nodes), type: type)
    }
  }

  /// Every argument parsed, and their consistent type: the sum of their
  /// types.
  private func consistent(_ arguments: [[CSSComponentValue]])
    -> (nodes: [CalculationNode], type: CalculationType)?
  {
    var nodes: [CalculationNode] = []
    var type: CalculationType?
    for argument in arguments {
      guard let parsed = parseSum(argument) else { return nil }
      if let sofar = type {
        guard let sum = CalculationType.adding(sofar, parsed.type) else { return nil }
        type = sum
      } else {
        type = parsed.type
      }
      nodes.append(parsed.node)
    }
    guard let type else { return nil }
    return (nodes, type)
  }

  /// `clamp(MIN, VAL, MAX)`, where either bound may be `none`.
  private func parseClamp(_ arguments: [[CSSComponentValue]]) -> Typed? {
    guard arguments.count == 3 else { return nil }
    let minimumIsNone = Self.isNone(arguments[0])
    let maximumIsNone = Self.isNone(arguments[2])
    let present = arguments.enumerated().filter { index, _ in
      !(index == 0 && minimumIsNone) && !(index == 2 && maximumIsNone)
    }
    guard let (nodes, type) = consistent(present.map(\.element)) else { return nil }
    var remaining = nodes[...]
    let minimum = minimumIsNone ? nil : remaining.removeFirst()
    let value = remaining.removeFirst()
    let maximum = maximumIsNone ? nil : remaining.removeFirst()
    return Typed(node: .clamp(minimum: minimum, value: value, maximum: maximum), type: type)
  }

  private static func isNone(_ argument: [CSSComponentValue]) -> Bool {
    let items = argument.filter { !$0.isWhitespace }
    guard items.count == 1, case .identifier(let name) = items[0].tokenKind else { return false }
    return name.lowercased() == "none"
  }

  /// `mod(A, B)` and `rem(A, B)`.
  private func parseModulus(isModulo: Bool, _ arguments: [[CSSComponentValue]]) -> Typed? {
    guard arguments.count == 2, let (nodes, type) = consistent(arguments) else { return nil }
    let node: CalculationNode =
      isModulo ? .modulo(nodes[0], nodes[1]) : .remainder(nodes[0], nodes[1])
    return Typed(node: node, type: type)
  }

  /// `atan2(A, B)`: any consistent type; an angle.
  private func parseArcTangent2(_ arguments: [[CSSComponentValue]]) -> Typed? {
    guard arguments.count == 2, let (nodes, type) = consistent(arguments),
      let angle = CalculationType(.angle).madeConsistent(with: type)
    else { return nil }
    let radians = CalculationNode.binary(.atan2, nodes[0], nodes[1])
    return Typed(node: .product([radians, .number(Self.degreesPerRadian)]), type: angle)
  }

  /// `log(A, B?)`: numbers.
  private func parseLogarithm(_ arguments: [[CSSComponentValue]]) -> Typed? {
    guard arguments.count == 1 || arguments.count == 2,
      let (nodes, type) = consistent(arguments), type.category == .number
    else { return nil }
    let base = nodes.count == 2 ? nodes[1] : .number(2.718_281_828_459_045)
    return Typed(node: .binary(.log, nodes[0], base), type: type)
  }

  /// `pow(A, B)`: numbers.
  private func parsePower(_ arguments: [[CSSComponentValue]]) -> Typed? {
    guard arguments.count == 2, let (nodes, type) = consistent(arguments),
      type.category == .number
    else { return nil }
    return Typed(node: .binary(.pow, nodes[0], nodes[1]), type: type)
  }

  /// `progress( no-clamp? A, B, C )` of CSS Values 5: any consistent type;
  /// a number made consistent with it.
  private func parseProgress(_ arguments: [[CSSComponentValue]]) -> Typed? {
    guard arguments.count == 3 else { return nil }
    var first = arguments[0].filter { !$0.isWhitespace }
    var isClamped = true
    if case .identifier(let name) = first.first?.tokenKind, name.lowercased() == "no-clamp" {
      isClamped = false
      first.removeFirst()
    }
    guard let (nodes, type) = consistent([first, arguments[1], arguments[2]]),
      type.category != nil,
      let result = CalculationType.number.madeConsistent(with: type)
    else { return nil }
    let node = CalculationNode.progress(
      value: nodes[0], start: nodes[1], end: nodes[2], isClamped: isClamped)
    return Typed(node: node, type: result)
  }

  /// The functions of one argument, with the argument types and result
  /// types of sections 10.4 to 10.6.
  private func unary(_ function: CalculationNode.UnaryFunction, _ argument: Typed) -> Typed? {
    let category = argument.type.category
    switch function {
    case .abs:
      return Typed(node: .unary(.abs, argument.node), type: argument.type)
    case .sign:
      guard let type = CalculationType.number.madeConsistent(with: argument.type) else {
        return nil
      }
      return Typed(node: .unary(.sign, argument.node), type: type)
    case .sin, .cos, .tan:
      guard category == .number || category == .dimension(.angle),
        let type = CalculationType.number.madeConsistent(with: argument.type)
      else { return nil }
      let radians: CalculationNode =
        category == .number
        ? argument.node : .product([argument.node, .number(1 / Self.degreesPerRadian)])
      return Typed(node: .unary(function, radians), type: type)
    case .asin, .acos, .atan:
      guard category == .number,
        let type = CalculationType(.angle).madeConsistent(with: argument.type)
      else { return nil }
      let degrees = CalculationNode.product([
        .unary(function, argument.node), .number(Self.degreesPerRadian),
      ])
      return Typed(node: degrees, type: type)
    case .exp, .sqrt:
      guard category == .number else { return nil }
      return Typed(node: .unary(function, argument.node), type: argument.type)
    }
  }
}
