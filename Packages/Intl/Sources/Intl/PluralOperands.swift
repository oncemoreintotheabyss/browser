/// The digits of a formatted number that UTS 35's plural operands are read
/// from: `n`, `i`, `v`, `w`, `f`, `t`, and `c` (also `e`).
///
/// UTS 35, Plural Operand Meanings: <https://unicode.org/reports/tr35/tr35-numbers.html#Plural_Operand_Meanings>
public struct PluralOperands: Hashable, Sendable {
  /// The integer digits without leading zeros, `0` for none.
  public let integerDigits: String
  /// The visible fraction digits, trailing zeros kept.
  public let fractionDigits: String
  /// The compact decimal exponent, 0 unless the number was written with one.
  public let exponent: Int

  /// The operands of a number written in ASCII digits, with an optional
  /// sign, fraction after `.`, and compact exponent after `c` or `e`, as
  /// ECMA-402's FormatNumericToString writes one; nil for anything else.
  public init?(formatted: String) {
    var text = Substring(formatted)
    if text.first == "-" || text.first == "+" { text = text.dropFirst() }
    var exponent = 0
    if let marker = text.firstIndex(where: { $0 == "c" || $0 == "e" }) {
      guard let value = Int(text[text.index(after: marker)...]) else { return nil }
      exponent = value
      text = text[..<marker]
    }
    let parts = text.split(separator: ".", omittingEmptySubsequences: false)
    guard parts.count <= 2, parts.allSatisfy({ !$0.isEmpty && $0.allSatisfy(\.isASCIIDigit) })
    else { return nil }
    let integer = parts[0].drop { $0 == "0" }
    integerDigits = integer.isEmpty ? "0" : String(integer)
    fractionDigits = parts.count == 2 ? String(parts[1]) : ""
    self.exponent = exponent
  }

  /// The value of an operand, reduced modulo `modulus` if there is one; nil
  /// for `n` when it has a fraction, which no rule's integers can equal.
  func value(of operand: Character, modulo modulus: Int?) -> Int? {
    let trimmedFraction = fractionDigits.reversed().drop { $0 == "0" }.reversed()
    switch operand {
    case "n":
      guard fractionDigits.allSatisfy({ $0 == "0" }) else { return nil }
      return Self.number(integerDigits, modulo: modulus)
    case "i": return Self.number(integerDigits, modulo: modulus)
    case "v": return Self.reduced(fractionDigits.count, modulo: modulus)
    case "w": return Self.reduced(trimmedFraction.count, modulo: modulus)
    case "f": return Self.number(fractionDigits, modulo: modulus)
    case "t": return Self.number(String(trimmedFraction), modulo: modulus)
    case "c", "e": return Self.reduced(exponent, modulo: modulus)
    default: return nil
    }
  }

  /// The number decimal digits write, modulo `modulus`, or capped at
  /// `Int.max` without one, beyond any value a rule compares with.
  static func number(_ digits: String, modulo modulus: Int?) -> Int {
    var value = 0
    for digit in digits.utf8 {
      let digitValue = Int(digit - UInt8(ascii: "0"))
      if let modulus {
        value = (value * 10 + digitValue) % modulus
      } else {
        guard value < (Int.max - 9) / 10 else { return Int.max }
        value = value * 10 + digitValue
      }
    }
    return value
  }

  static func reduced(_ value: Int, modulo modulus: Int?) -> Int {
    guard let modulus else { return value }
    return value % modulus
  }
}

extension Character {
  fileprivate var isASCIIDigit: Bool { ("0"..."9").contains(self) }
}
