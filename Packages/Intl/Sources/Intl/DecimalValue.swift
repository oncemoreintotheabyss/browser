/// An exact decimal number, as ECMA-402's Intl mathematical value holds a
/// finite Number: its digits as Number::toString writes them, and its sign,
/// negative zero included.
///
/// ECMA-402 section 15.5.16, ToIntlMathematicalValue: <https://tc39.es/ecma402/#sec-tointlmathematicalvalue>
public struct DecimalValue: Hashable, Sendable {
  /// True for a number below zero and for negative zero.
  public let isNegative: Bool
  /// The significand's digits, 0 through 9, without leading or trailing
  /// zeros; empty for zero.
  let digits: [UInt8]
  /// The power of ten the significand is multiplied by; 0 for zero.
  let exponent: Int

  /// The value `digits × 10^exponent`, with its zeros moved out of the
  /// digits.
  init(isNegative: Bool, digits: [UInt8], exponent: Int) {
    var significant = Array(digits.drop { $0 == 0 })
    var power = exponent
    while significant.last == 0 {
      significant.removeLast()
      power += 1
    }
    self.isNegative = isNegative
    self.digits = significant
    self.exponent = significant.isEmpty ? 0 : power
  }

  /// The number a string of ASCII digits writes, with an optional sign,
  /// fraction after `.`, and exponent after `e`, as Number::toString writes
  /// a finite Number; nil for anything else.
  public init?(parsing text: String) {
    var rest = Substring(text)
    var negative = false
    if let sign = rest.first, sign == "-" || sign == "+" {
      negative = sign == "-"
      rest = rest.dropFirst()
    }
    var power = 0
    if let marker = rest.firstIndex(where: { $0 == "e" || $0 == "E" }) {
      guard let value = Self.exponent(rest[rest.index(after: marker)...]) else { return nil }
      power = value
      rest = rest[..<marker]
    }
    let parts = rest.split(separator: ".", omittingEmptySubsequences: false)
    guard parts.count <= 2, parts.allSatisfy({ !$0.isEmpty && $0.allSatisfy(\.isASCIIDigit) })
    else { return nil }
    let fraction = parts.count == 2 ? parts[1] : ""
    let digits = (parts[0] + fraction).compactMap { $0.wholeNumberValue.map(UInt8.init) }
    self.init(isNegative: negative, digits: digits, exponent: power - fraction.count)
  }

  public var isZero: Bool { digits.isEmpty }

  /// Whether the value has no fraction.
  public var isInteger: Bool { exponent >= 0 }

  /// The value without its sign.
  var magnitude: DecimalValue {
    DecimalValue(isNegative: false, digits: digits, exponent: exponent)
  }

  /// The power of ten of the first digit of a value that is not zero: the
  /// `e` of `n × 10^e` with `1 ≤ n < 10`.
  var leadingMagnitude: Int { digits.count - 1 + exponent }

  /// The value with the sign of a number that is negative when `negative`.
  func signed(negative: Bool) -> DecimalValue {
    DecimalValue(isNegative: negative, digits: digits, exponent: exponent)
  }

  /// The value times `10^power`, as a percent is the number times 100.
  func scaled(byPowerOfTen power: Int) -> DecimalValue {
    DecimalValue(isNegative: isNegative, digits: digits, exponent: exponent + power)
  }

  /// The digits of the integer `self / 10^magnitude`, for a value that is
  /// a multiple of `10^magnitude`; `0` for zero.
  func integerDigits(atMagnitude magnitude: Int) -> String {
    guard !isZero else { return "0" }
    let written = digits.map(String.init).joined()
    return written + String(repeating: "0", count: max(exponent - magnitude, 0))
  }

  /// An exponent's digits after an optional sign.
  private static func exponent(_ text: Substring) -> Int? {
    let unsigned = text.first == "+" || text.first == "-" ? text.dropFirst() : text
    guard !unsigned.isEmpty, unsigned.allSatisfy(\.isASCIIDigit) else { return nil }
    return Int(text)
  }
}

extension Character {
  fileprivate var isASCIIDigit: Bool { ("0"..."9").contains(self) }
}
