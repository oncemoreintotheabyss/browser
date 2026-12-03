/// The UTF-16 code units the numeric grammars name.
enum CodeUnit {
  static let digitNine = UInt16(UInt8(ascii: "9"))
  static let digitZero = UInt16(UInt8(ascii: "0"))
  static let fullStop = UInt16(UInt8(ascii: "."))
  static let hyphenMinus = UInt16(UInt8(ascii: "-"))
  static let lowLine = UInt16(UInt8(ascii: "_"))
  static let lowercaseA = UInt16(UInt8(ascii: "a"))
  static let lowercaseB = UInt16(UInt8(ascii: "b"))
  static let lowercaseE = UInt16(UInt8(ascii: "e"))
  static let lowercaseN = UInt16(UInt8(ascii: "n"))
  static let lowercaseO = UInt16(UInt8(ascii: "o"))
  static let lowercaseX = UInt16(UInt8(ascii: "x"))
  static let lowercaseZ = UInt16(UInt8(ascii: "z"))
  static let plusSign = UInt16(UInt8(ascii: "+"))
  static let uppercaseA = UInt16(UInt8(ascii: "A"))
  static let uppercaseB = UInt16(UInt8(ascii: "B"))
  static let uppercaseE = UInt16(UInt8(ascii: "E"))
  static let uppercaseO = UInt16(UInt8(ascii: "O"))
  static let uppercaseX = UInt16(UInt8(ascii: "X"))
  static let uppercaseZ = UInt16(UInt8(ascii: "Z"))

  /// The value of a code unit as a digit in radixes up to 36: 0 to 9 for
  /// "0" to "9", and 10 to 35 for "a" to "z" in either case. `nil` for
  /// anything else.
  static func digitValue(_ codeUnit: UInt16) -> UInt32? {
    switch codeUnit {
    case digitZero...digitNine: UInt32(codeUnit - digitZero)
    case lowercaseA...lowercaseZ: UInt32(codeUnit - lowercaseA) + 10
    case uppercaseA...uppercaseZ: UInt32(codeUnit - uppercaseA) + 10
    default: nil
    }
  }
}
