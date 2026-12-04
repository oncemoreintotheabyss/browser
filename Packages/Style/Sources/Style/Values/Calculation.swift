import CSSParser

/// `calc()` over numbers, lengths, and percentages: CSS Values 4, section
/// 10.1, "Basic Arithmetic".
///
/// Only sums and products that stay linear are supported, which is every
/// `calc()` whose result is a `<length-percentage>` or a `<number>`:
/// multiplying needs a number on one side and dividing needs one on the
/// right (section 10.9, "Type Checking"). `min()`, `max()`, `clamp()`, and
/// the other math functions are not, so a declaration using them is
/// invalid here.
enum Calculation {
  /// A calculation's value: a number, or a sum of lengths and a percentage.
  enum Value: Equatable {
    case number(Double)
    case length(SpecifiedLength)
  }

  /// Whether `name` is a function this parser evaluates.
  static func isCalculation(_ name: String) -> Bool {
    name.lowercased() == "calc"
  }

  /// Evaluates the arguments of a `calc()`.
  static func evaluate(_ arguments: [CSSComponentValue]) -> Value? {
    var parser = Parser(arguments)
    guard let value = parser.parseSum(), parser.isAtEnd else { return nil }
    return value
  }

  /// A recursive-descent parser for `<calc-sum>`, keeping white space
  /// because `+` and `-` need it on both sides (section 10.1).
  private struct Parser {
    let values: [CSSComponentValue]
    var position = 0

    init(_ values: [CSSComponentValue]) {
      self.values = values
    }

    var isAtEnd: Bool {
      skipWhitespaceCount(from: position) == values.count
    }

    private func skipWhitespaceCount(from start: Int) -> Int {
      var index = start
      while index < values.count, values[index].isWhitespace { index += 1 }
      return index
    }

    /// `<calc-sum> = <calc-product> [ [ '+' | '-' ] <calc-product> ]*`
    mutating func parseSum() -> Value? {
      guard var sum = parseProduct() else { return nil }
      while let sign = consumeSumOperator() {
        guard let operand = parseProduct() else { return nil }
        guard let combined = Self.add(sum, operand, factor: sign) else { return nil }
        sum = combined
      }
      return sum
    }

    /// A `+` or `-` with white space on both sides, as 1 or -1.
    private mutating func consumeSumOperator() -> Double? {
      guard position < values.count, values[position].isWhitespace else { return nil }
      let operatorIndex = skipWhitespaceCount(from: position)
      guard operatorIndex + 1 < values.count, values[operatorIndex + 1].isWhitespace else {
        return nil
      }
      let factor: Double
      switch values[operatorIndex].tokenKind {
      case .delimiter("+"): factor = 1
      case .delimiter("-"): factor = -1
      default: return nil
      }
      position = operatorIndex + 1
      return factor
    }

    /// `<calc-product> = <calc-value> [ [ '*' | '/' ] <calc-value> ]*`
    mutating func parseProduct() -> Value? {
      guard var product = parseValue() else { return nil }
      while true {
        let operatorIndex = skipWhitespaceCount(from: position)
        guard operatorIndex < values.count else { return product }
        let isDivision: Bool
        switch values[operatorIndex].tokenKind {
        case .delimiter("*"): isDivision = false
        case .delimiter("/"): isDivision = true
        default: return product
        }
        position = operatorIndex + 1
        guard let operand = parseValue() else { return nil }
        guard let result = Self.multiply(product, operand, dividing: isDivision) else {
          return nil
        }
        product = result
      }
    }

    /// A number, dimension, percentage, constant, parenthesized sum, or
    /// nested `calc()`.
    mutating func parseValue() -> Value? {
      position = skipWhitespaceCount(from: position)
      guard position < values.count else { return nil }
      let value = values[position]
      position += 1
      switch value {
      case .block(let block) where block.kind == .parenthesis:
        return Calculation.evaluate(block.value)
      case .function(let function) where Calculation.isCalculation(function.name):
        return Calculation.evaluate(function.value)
      case .token(let token):
        return Self.leaf(token.kind)
      default:
        return nil
      }
    }

    private static func leaf(_ kind: CSSToken.Kind) -> Value? {
      switch kind {
      case .number(let number):
        return .number(number.value)
      case .percentage(let number):
        return .length(.percent(number.value))
      case .dimension(let number, let unit):
        guard let unit = LengthUnit(unit: unit) else { return nil }
        return .length(SpecifiedLength(number.value, unit))
      case .identifier(let name):
        return constant(name.lowercased()).map(Value.number)
      default:
        return nil
      }
    }

    /// The numeric constants of section 10.7.1.
    private static func constant(_ name: String) -> Double? {
      switch name {
      case "e": 2.718_281_828_459_045
      case "infinity": .infinity
      case "-infinity": -.infinity
      case "nan": .nan
      case "pi": Double.pi
      default: nil
      }
    }

    private static func add(_ lhs: Value, _ rhs: Value, factor: Double) -> Value? {
      switch (lhs, rhs) {
      case (.number(let left), .number(let right)): .number(left + right * factor)
      case (.length(let left), .length(let right)): .length(left + right * factor)
      default: nil
      }
    }

    private static func multiply(_ lhs: Value, _ rhs: Value, dividing: Bool) -> Value? {
      switch (lhs, rhs) {
      case (.number(let left), .number(let right)):
        return .number(dividing ? left / right : left * right)
      case (.length(let left), .number(let right)):
        return .length(left * (dividing ? 1 / right : right))
      case (.number(let left), .length(let right)):
        return dividing ? nil : .length(right * left)
      case (.length, .length):
        return nil
      }
    }
  }
}
