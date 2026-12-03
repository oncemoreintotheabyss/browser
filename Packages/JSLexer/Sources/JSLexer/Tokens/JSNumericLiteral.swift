/// A `NumericLiteral`.
public struct JSNumericLiteral: Sendable, Equatable {
  /// How the literal was written.
  public var notation: Notation

  /// What the literal denotes.
  public var value: Value

  public init(notation: Notation, value: Value) {
    self.notation = notation
    self.value = value
  }

  public enum Notation: Sendable, Hashable, CaseIterable {
    /// `0b` or `0B` followed by binary digits.
    case binary

    /// A `DecimalLiteral` or `DecimalBigIntegerLiteral` that is not one of the legacy forms.
    case decimal

    /// `0x` or `0X` followed by hexadecimal digits.
    case hexadecimal

    /// A `LegacyOctalIntegerLiteral` such as `017`. A Syntax Error in strict mode code, which the parser reports.
    case legacyOctal

    /// A `NonOctalDecimalIntegerLiteral` such as `089`, optionally with a fraction and exponent. Decimal,
    /// but a Syntax Error in strict mode code, which the parser reports.
    case nonOctalDecimal

    /// `0o` or `0O` followed by octal digits.
    case octal

    /// The base the digits are written in.
    public var radix: Int {
      switch self {
      case .binary: 2
      case .decimal, .nonOctalDecimal: 10
      case .hexadecimal: 16
      case .legacyOctal, .octal: 8
      }
    }
  }

  public enum Value: Sendable, Equatable {
    /// A BigInt literal. `digits` are the literal's digits in the notation's radix, without the radix
    /// prefix, numeric separators, or the `n` suffix.
    case bigInt(digits: String)

    /// A Number literal: the literal's mathematical value rounded to the nearest double, ties to even.
    case number(Double)
  }
}
