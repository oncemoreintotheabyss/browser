/// Names for the ASCII code units the lexical grammar mentions.
enum ASCII {
  static let tab: UInt8 = 0x09
  static let lineFeed: UInt8 = 0x0A
  static let verticalTab: UInt8 = 0x0B
  static let formFeed: UInt8 = 0x0C
  static let carriageReturn: UInt8 = 0x0D
  static let space: UInt8 = 0x20
  static let exclamationMark = UInt8(ascii: "!")
  static let doubleQuote = UInt8(ascii: "\"")
  static let numberSign = UInt8(ascii: "#")
  static let dollarSign = UInt8(ascii: "$")
  static let singleQuote = UInt8(ascii: "'")
  static let asterisk = UInt8(ascii: "*")
  static let plus = UInt8(ascii: "+")
  static let minus = UInt8(ascii: "-")
  static let dot = UInt8(ascii: ".")
  static let slash = UInt8(ascii: "/")
  static let zero = UInt8(ascii: "0")
  static let seven = UInt8(ascii: "7")
  static let nine = UInt8(ascii: "9")
  static let lessThan = UInt8(ascii: "<")
  static let greaterThan = UInt8(ascii: ">")
  static let questionMark = UInt8(ascii: "?")
  static let uppercaseA = UInt8(ascii: "A")
  static let uppercaseF = UInt8(ascii: "F")
  static let uppercaseZ = UInt8(ascii: "Z")
  static let leftBracket = UInt8(ascii: "[")
  static let backslash = UInt8(ascii: "\\")
  static let rightBracket = UInt8(ascii: "]")
  static let underscore = UInt8(ascii: "_")
  static let backtick = UInt8(ascii: "`")
  static let lowercaseA = UInt8(ascii: "a")
  static let lowercaseE = UInt8(ascii: "e")
  static let lowercaseF = UInt8(ascii: "f")
  static let lowercaseN = UInt8(ascii: "n")
  static let lowercaseU = UInt8(ascii: "u")
  static let lowercaseX = UInt8(ascii: "x")
  static let lowercaseZ = UInt8(ascii: "z")
  static let leftBrace = UInt8(ascii: "{")
  static let rightBrace = UInt8(ascii: "}")

  static func isDecimalDigit(_ byte: UInt8) -> Bool {
    byte >= zero && byte <= nine
  }

  /// The value of a hexadecimal digit, or `nil` if `byte` is not one.
  static func hexadecimalDigitValue(_ byte: UInt8) -> UInt8? {
    switch byte {
    case zero...nine: byte - zero
    case lowercaseA...lowercaseF: byte - lowercaseA + 10
    case uppercaseA...uppercaseF: byte - uppercaseA + 10
    default: nil
    }
  }

  /// Whether `byte` is an ASCII `IdentifierStartChar`: a letter, `$`, or `_`.
  static func isIdentifierStart(_ byte: UInt8) -> Bool {
    switch byte {
    case lowercaseA...lowercaseZ, uppercaseA...uppercaseZ, dollarSign, underscore: true
    default: false
    }
  }

  /// Whether `byte` is an ASCII `IdentifierPartChar`: a letter, a digit, `$`, or `_`.
  static func isIdentifierPart(_ byte: UInt8) -> Bool {
    isIdentifierStart(byte) || isDecimalDigit(byte)
  }
}
