/// parseFloat ( string ), from step 2 on: for a `string` that is already a
/// String, given as its UTF-16 code units.
///
/// Leading white space is skipped, then the longest prefix that is a
/// StrDecimalLiteral is converted: an optional sign, then "Infinity" or a
/// decimal literal. Whatever follows is ignored, so "1.5px" is 1.5, "1e" is 1
/// and "0x10" is 0. The result is NaN when there is no such prefix. "-0"
/// gives `-0`.
///
/// ECMA-262 section 19.2.4: <https://tc39.es/ecma262/#sec-parsefloat-string>
public func parseFloat(_ string: some Collection<UInt16>) -> Double {
  var unsigned = string.droppingLeadingStrWhiteSpace()

  let isNegative = unsigned.first == CodeUnit.hyphenMinus
  if isNegative || unsigned.first == CodeUnit.plusSign {
    unsigned = unsigned.dropFirst()
  }

  let magnitude: Double
  if unsigned.starts(with: "Infinity".utf16) {
    magnitude = .infinity
  } else {
    var scanner = DecimalLiteralScanner(unsigned, allowsSeparators: false)
    guard let decimal = scanner.scan() else { return .nan }
    magnitude = decimal.value
  }
  return isNegative ? -magnitude : magnitude
}
