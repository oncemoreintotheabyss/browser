/// parseInt ( string, radix ), from step 3 on: for a `string` that is already
/// a String, given as its UTF-16 code units, and a `radix` that has already
/// been through ToInt32.
///
/// Leading white space is skipped, then an optional sign, then as many digits
/// of the radix as there are; whatever follows is ignored. A radix of 0 (what
/// an absent or `undefined` radix converts to) means 10, or 16 when the digits
/// start with "0x" or "0X"; a radix of 16 allows that prefix too. The result is
/// NaN when the radix is neither 0 nor in 2...36, or when there are no digits.
///
/// The value is exact: the integer the digits denote, rounded once to the
/// nearest Number, in every radix and for any number of digits. "-0" gives
/// `-0`.
///
/// ECMA-262 section 19.2.5: <https://tc39.es/ecma262/#sec-parseint-string-radix>
public func parseInt(_ string: some Collection<UInt16>, radix: Int32 = 0) -> Double {
  guard radix == 0 || (2...36).contains(radix) else { return .nan }
  var radix = UInt32(radix)
  var rest = string.droppingLeadingStrWhiteSpace()

  let isNegative = rest.first == CodeUnit.hyphenMinus
  if isNegative || rest.first == CodeUnit.plusSign {
    rest = rest.dropFirst()
  }

  if radix == 0 || radix == 16 {
    let afterZero = rest.dropFirst()
    let hasHexadecimalPrefix =
      rest.first == CodeUnit.digitZero
      && (afterZero.first == CodeUnit.lowercaseX || afterZero.first == CodeUnit.uppercaseX)
    if hasHexadecimalPrefix {
      rest = afterZero.dropFirst()
      radix = 16
    }
  }
  if radix == 0 { radix = 10 }

  var digits: [UInt32] = []
  for codeUnit in rest {
    guard let digit = CodeUnit.digitValue(codeUnit), digit < radix else { break }
    digits.append(digit)
  }
  guard !digits.isEmpty else { return .nan }

  let magnitude = radixIntegerValue(digits: digits, radix: radix)
  return isNegative ? -magnitude : magnitude
}
