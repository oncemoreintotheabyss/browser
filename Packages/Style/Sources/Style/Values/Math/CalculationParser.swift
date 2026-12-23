import CSSParser

/// Parses math functions into calculation trees and types them: CSS
/// Values 4, section 10.8 ("Syntax") and section 10.9 ("Type Checking").
struct CalculationParser {
  /// A calculation and its type.
  struct Typed {
    var node: CalculationNode
    var type: CalculationType
  }

  /// What percentages resolve against where the math function is used
  /// (section 10.9.1, "Calculation Contexts"): a length in `width`, nil
  /// where a percentage stands for itself, as in `opacity`.
  var percentagesResolveAgainst: CalculationType.BaseType?

  /// Keywords the context adds to `<calc-keyword>` (section 10.7.3), such
  /// as the channel keywords of relative color syntax, as numbers.
  var keywords: [String: Double] = [:]

  /// The math functions, by lowercase name.
  static let functionNames: Set<String> = [
    "abs", "acos", "asin", "atan", "atan2", "calc", "clamp", "cos", "exp", "hypot", "log",
    "max", "min", "mod", "pow", "progress", "rem", "round", "sibling-count", "sibling-index",
    "sign", "sin",
    "sqrt", "tan",
  ]

  /// Whether `name` is a math function.
  static func isMathFunction(_ name: String) -> Bool {
    functionNames.contains(name.lowercased())
  }

  /// Parses the component value `value` when it is a math function.
  func parse(_ value: CSSComponentValue) -> Typed? {
    guard case .function(let function) = value else { return nil }
    return parseFunction(function)
  }

  /// Parses a math function, or nil when it is not one or is invalid.
  func parseFunction(_ function: CSSFunction) -> Typed? {
    let name = function.name.lowercased()
    guard Self.functionNames.contains(name) else { return nil }
    var arguments = Self.splitArguments(function.value)
    if name == "round", let strategy = Self.roundingStrategy(arguments.first) {
      arguments.removeFirst()
      return parseRound(strategy: strategy, arguments)
    }
    return parseFunction(named: name, arguments)
  }

  /// A whole argument as a `<calc-sum>`.
  func parseSum(_ values: [CSSComponentValue]) -> Typed? {
    var reader = Reader(values: values, parser: self)
    guard let sum = reader.parseSum(), reader.isAtEnd else { return nil }
    return sum
  }

  /// The function's arguments, split at top-level commas. An empty
  /// argument is kept, so that `min(1px,)` is invalid.
  private static func splitArguments(_ values: [CSSComponentValue]) -> [[CSSComponentValue]] {
    var arguments: [[CSSComponentValue]] = [[]]
    for value in values {
      if value.tokenKind == .comma {
        arguments.append([])
      } else {
        arguments[arguments.count - 1].append(value)
      }
    }
    return arguments
  }

  /// A leading `<rounding-strategy>` argument. `line-width` is not
  /// supported (see Decisions), which makes the function invalid.
  private static func roundingStrategy(_ argument: [CSSComponentValue]?)
    -> CalculationNode.RoundingStrategy?
  {
    let items = argument?.filter { !$0.isWhitespace } ?? []
    guard items.count == 1, case .identifier(let name) = items[0].tokenKind else { return nil }
    return CalculationNode.RoundingStrategy(rawValue: name.lowercased())
  }

  /// `round(A, B?)` after its strategy: B may be left out when A is a
  /// number, and defaults to 1 (section 10.3).
  func parseRound(
    strategy: CalculationNode.RoundingStrategy, _ arguments: [[CSSComponentValue]]
  ) -> Typed? {
    guard arguments.count == 1 || arguments.count == 2,
      let value = parseSum(arguments[0])
    else { return nil }
    guard arguments.count == 2 else {
      guard value.type.isNumberOnceResolved else { return nil }
      return Typed(node: .round(strategy, value.node, .number(1)), type: value.type)
    }
    guard let step = parseSum(arguments[1]),
      let type = CalculationType.adding(value.type, step.type)
    else { return nil }
    return Typed(node: .round(strategy, value.node, step.node), type: type)
  }
}

extension CalculationParser {
  /// A recursive-descent reader of `<calc-sum>`, keeping white space
  /// because `+` and `-` need it on both sides (section 10.8).
  struct Reader {
    let values: [CSSComponentValue]
    let parser: CalculationParser
    var position = 0

    var isAtEnd: Bool { skipWhitespace(from: position) == values.count }

    private func skipWhitespace(from start: Int) -> Int {
      var index = start
      while index < values.count, values[index].isWhitespace { index += 1 }
      return index
    }

    /// `<calc-sum> = <calc-product> [ [ '+' | '-' ] <calc-product> ]*`
    mutating func parseSum() -> Typed? {
      guard let first = parseProduct() else { return nil }
      var nodes = [first.node]
      var type = first.type
      while let isSubtraction = consumeSumOperator() {
        guard let operand = parseProduct(),
          let sumType = CalculationType.adding(type, operand.type)
        else { return nil }
        nodes.append(isSubtraction ? .negate(operand.node) : operand.node)
        type = sumType
      }
      return Typed(node: nodes.count == 1 ? nodes[0] : .sum(nodes), type: type)
    }

    /// A `+` or `-` with white space on both sides; true for `-`.
    private mutating func consumeSumOperator() -> Bool? {
      guard position < values.count, values[position].isWhitespace else { return nil }
      let operatorIndex = skipWhitespace(from: position)
      guard operatorIndex + 1 < values.count, values[operatorIndex + 1].isWhitespace else {
        return nil
      }
      let isSubtraction: Bool
      switch values[operatorIndex].tokenKind {
      case .delimiter("+"): isSubtraction = false
      case .delimiter("-"): isSubtraction = true
      default: return nil
      }
      position = operatorIndex + 1
      return isSubtraction
    }

    /// `<calc-product> = <calc-value> [ [ '*' | '/' ] <calc-value> ]*`
    mutating func parseProduct() -> Typed? {
      guard let first = parseValue() else { return nil }
      var nodes = [first.node]
      var type = first.type
      while true {
        let operatorIndex = skipWhitespace(from: position)
        guard operatorIndex < values.count else { break }
        let isDivision: Bool
        switch values[operatorIndex].tokenKind {
        case .delimiter("*"): isDivision = false
        case .delimiter("/"): isDivision = true
        default: return Typed(node: nodes.count == 1 ? nodes[0] : .product(nodes), type: type)
        }
        position = operatorIndex + 1
        guard let operand = parseValue(),
          let productType = CalculationType.multiplying(
            type, isDivision ? operand.type.inverted : operand.type)
        else { return nil }
        nodes.append(isDivision ? .invert(operand.node) : operand.node)
        type = productType
      }
      return Typed(node: nodes.count == 1 ? nodes[0] : .product(nodes), type: type)
    }

    /// `<calc-value>`: a number, dimension, percentage, keyword,
    /// parenthesized sum, or nested math function.
    mutating func parseValue() -> Typed? {
      position = skipWhitespace(from: position)
      guard position < values.count else { return nil }
      let value = values[position]
      position += 1
      switch value {
      case .block(let block) where block.kind == .parenthesis:
        return parser.parseSum(block.value)
      case .function(let function):
        return parser.parseFunction(function)
      case .token(let token):
        return parser.leaf(token.kind)
      default:
        return nil
      }
    }
  }

  /// A terminal value and its type (section 10.9).
  func leaf(_ kind: CSSToken.Kind) -> Typed? {
    switch kind {
    case .number(let number):
      return Typed(node: .number(Self.unsigned(number.value)), type: .number)
    case .percentage(let number):
      let type = CalculationType.percentage(resolvedAgainst: percentagesResolveAgainst)
      return Typed(node: .percentage(Self.unsigned(number.value)), type: type)
    case .dimension(let number, let unitName):
      let value = Self.unsigned(number.value)
      if let unit = LengthUnit(unit: unitName) {
        return Typed(node: .length(value, unit), type: CalculationType(.length))
      }
      guard let (base, factor) = DimensionUnit.canonical(unitName),
        let canonical = DimensionUnit.canonicalUnit(of: base)
      else { return nil }
      return Typed(node: .dimension(value * factor, canonical), type: CalculationType(base))
    case .identifier(let name):
      return keyword(name.lowercased()).map { Typed(node: .number($0), type: .number) }
    default:
      return nil
    }
  }

  /// A written zero is unsigned: `0`, `+0`, and `-0` are all 0⁺ (section
  /// 10.9.2).
  private static func unsigned(_ value: Double) -> Double {
    value == 0 ? 0 : value
  }

  /// `<calc-keyword>`: the constants of section 10.7.1 and 10.7.2, and the
  /// context's own keywords.
  private func keyword(_ name: String) -> Double? {
    switch name {
    case "e": 2.718_281_828_459_045
    case "pi": Double.pi
    case "infinity": .infinity
    case "-infinity": -.infinity
    case "nan": .nan
    default: keywords[name]
    }
  }
}
