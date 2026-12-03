/// Recognizes the longest unsigned decimal literal at the start of some code
/// units and computes its value, correctly rounded.
///
/// The grammar is the part that StrUnsignedDecimalLiteral (without
/// `Infinity`) and DecimalLiteral have in common:
///
///     DecimalDigits . DecimalDigits(opt) ExponentPart(opt)
///     . DecimalDigits ExponentPart(opt)
///     DecimalDigits ExponentPart(opt)
///
/// The value is rounded by Swift's `Double(String)`, which was measured to be
/// correctly rounded for any number of digits. That is exact where RoundMVResult
/// allows an implementation to stop at 20 significant digits. Because
/// `Double(String)` accepts more than this grammar (hex floats, "inf", "nan", a
/// sign, anything after a NUL), it is only ever given text rebuilt from the
/// digits recognized here.
///
/// ECMA-262 sections 7.1.4.1 and 12.9.3:
/// <https://tc39.es/ecma262/#sec-tonumber-applied-to-the-string-type>,
/// <https://tc39.es/ecma262/#sec-literals-numeric-literals>
struct DecimalLiteralScanner<CodeUnits: Collection<UInt16>> {
  /// A literal found at the start of the code units.
  struct Literal {
    /// The Number value of the literal.
    var value: Double
    /// The position just after the literal.
    var end: CodeUnits.Index
  }

  private let codeUnits: CodeUnits
  /// Whether a NumericLiteralSeparator ("_") may stand between two digits:
  /// the `[+Sep]` parameter of the grammar.
  private let allowsSeparators: Bool
  private var position: CodeUnits.Index
  /// The literal rewritten as `digits.digits e sign digits` for `Double(String)`.
  private var text: [UInt8] = []

  init(_ codeUnits: CodeUnits, allowsSeparators: Bool) {
    self.codeUnits = codeUnits
    self.allowsSeparators = allowsSeparators
    position = codeUnits.startIndex
  }

  /// The longest literal the code units start with, or `nil` when they do not
  /// start with one.
  mutating func scan() -> Literal? {
    let integerDigitCount = scanDigits()
    if integerDigitCount == 0 { text.append(UInt8(ascii: "0")) }
    text.append(UInt8(ascii: "."))

    var fractionDigitCount = 0
    if peek() == CodeUnit.fullStop {
      let pointPosition = position
      codeUnits.formIndex(after: &position)
      fractionDigitCount = scanDigits()
      // A point needs a digit on at least one side, and a separator may not
      // follow it: "1." and ".5" are literals, "." is not.
      if integerDigitCount == 0 && fractionDigitCount == 0 { position = pointPosition }
    }
    guard integerDigitCount > 0 || fractionDigitCount > 0 else { return nil }
    if fractionDigitCount == 0 { text.append(UInt8(ascii: "0")) }

    scanExponentPart()
    guard let value = Double(asciiString(text)) else {
      preconditionFailure("A recognized decimal literal always has a value")
    }
    return Literal(value: value, end: position)
  }

  private func peek() -> UInt16? {
    position == codeUnits.endIndex ? nil : codeUnits[position]
  }

  private func isDecimalDigit(_ codeUnit: UInt16?) -> Bool {
    guard let codeUnit else { return false }
    return (CodeUnit.digitZero...CodeUnit.digitNine).contains(codeUnit)
  }

  /// Consumes DecimalDigits, copying the digits to `text`, and returns how
  /// many digits there were.
  private mutating func scanDigits() -> Int {
    var count = 0
    while let codeUnit = peek() {
      if isDecimalDigit(codeUnit) {
        text.append(UInt8(codeUnit))
        count += 1
        codeUnits.formIndex(after: &position)
      } else if allowsSeparators, count > 0, codeUnit == CodeUnit.lowLine {
        // A separator belongs to the digits only when a digit follows it.
        let afterSeparator = codeUnits.index(after: position)
        guard afterSeparator != codeUnits.endIndex, isDecimalDigit(codeUnits[afterSeparator]) else {
          break
        }
        position = afterSeparator
      } else {
        break
      }
    }
    return count
  }

  /// Consumes an ExponentPart if a complete one is next. An "e" that no digits
  /// follow is not part of the literal.
  private mutating func scanExponentPart() {
    guard let indicator = peek(),
      indicator == CodeUnit.lowercaseE || indicator == CodeUnit.uppercaseE
    else {
      return
    }
    let positionBefore = position
    let textCountBefore = text.count
    codeUnits.formIndex(after: &position)
    text.append(UInt8(ascii: "e"))
    if let sign = peek(), sign == CodeUnit.plusSign || sign == CodeUnit.hyphenMinus {
      text.append(UInt8(sign))
      codeUnits.formIndex(after: &position)
    }
    if scanDigits() == 0 {
      position = positionBefore
      text.removeSubrange(textCountBefore...)
    }
  }
}
