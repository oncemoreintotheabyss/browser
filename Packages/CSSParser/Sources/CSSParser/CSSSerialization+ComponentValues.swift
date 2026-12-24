extension CSSSerialization {
  /// Component values written back out: CSS Syntax Level 3, section 9.
  /// The result tokenizes back to the same tokens, with an empty comment
  /// between two tokens that would otherwise run together (section 9.1's
  /// table). A number keeps its sign character and type flag but not the
  /// digits it was written with: `1.50` is written `1.5`.
  public static func componentValues(_ values: [CSSComponentValue]) -> String {
    var writer = ComponentValueWriter()
    writer.write(values)
    return writer.output
  }

  /// A number's text: its sign character, then an integer's digits or the
  /// shortest decimal that reads back as the same value, with a fraction
  /// or exponent so that a number stays a number.
  static func number(_ number: CSSNumericValue) -> String {
    let sign =
      switch number.sign {
      case .minus: "-"
      case .plus: "+"
      case nil: ""
      }
    let magnitude = abs(number.value)
    if number.isInteger, magnitude < 1e15 {
      return sign + String(Int(magnitude))
    }
    return sign + magnitude.description
  }

  /// A dimension's unit, escaped so that it does not read as the
  /// number's exponent.
  static func unit(_ unit: String) -> String {
    let scalars = Array(unit.unicodeScalars)
    guard let first = scalars.first, first == "e" || first == "E", scalars.count > 1 else {
      return identifier(unit)
    }
    let digits: ClosedRange<Unicode.Scalar> = "0"..."9"
    let second = scalars[1]
    let third = scalars.count > 2 ? scalars[2] : nil
    let startsExponent =
      digits.contains(second)
      || ((second == "+" || second == "-") && third.map(digits.contains) == true)
    guard startsExponent else { return identifier(unit) }
    return escapedAsCodePoint(first) + name(String(unit.dropFirst()))
  }

  /// A hash token's name, which may start with a digit or `-`: every code
  /// point that is not a name code point escaped.
  static func name(_ name: String) -> String {
    var result = ""
    for scalar in name.unicodeScalars {
      switch scalar.value {
      case 0x00: result.unicodeScalars.append("\u{FFFD}")
      case 0x01...0x1F, 0x7F: result += escapedAsCodePoint(scalar)
      default:
        if scalar.value < 0x80 && !scalar.isIdent { result += "\\" }
        result.unicodeScalars.append(scalar)
      }
    }
    return result
  }

  /// The contents of an unquoted `url()`, with white space, quotes,
  /// parentheses, backslashes, and control characters escaped.
  static func url(_ value: String) -> String {
    var result = "url("
    for scalar in value.unicodeScalars {
      switch scalar.value {
      case 0x00: result.unicodeScalars.append("\u{FFFD}")
      case 0x01...0x20, 0x7F: result += escapedAsCodePoint(scalar)
      case 0x22, 0x27, 0x28, 0x29, 0x5C:
        result += "\\"
        result.unicodeScalars.append(scalar)
      default: result.unicodeScalars.append(scalar)
      }
    }
    return result + ")"
  }
}
