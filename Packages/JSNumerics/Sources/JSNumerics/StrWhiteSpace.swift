/// Whether a code unit is a StrWhiteSpaceChar: WhiteSpace or LineTerminator.
///
/// WhiteSpace is TAB, VT, FF, ZWNBSP and every code point in the Unicode
/// "Space_Separator" (Zs) category; LineTerminator is LF, CR, LS and PS. All
/// of them lie in the Basic Multilingual Plane, so one code unit decides.
/// U+180E (MONGOLIAN VOWEL SEPARATOR) left Zs in Unicode 6.3 and is not here.
///
/// ECMA-262 sections 7.1.4.1, 12.2 and 12.3:
/// <https://tc39.es/ecma262/#sec-tonumber-applied-to-the-string-type>
func isStrWhiteSpaceChar(_ codeUnit: UInt16) -> Bool {
  switch codeUnit {
  // TAB, LF, VT, FF, CR, then SPACE.
  case 0x0009...0x000D, 0x0020: true
  // NO-BREAK SPACE, OGHAM SPACE MARK, EN QUAD through HAIR SPACE, NARROW
  // NO-BREAK SPACE, MEDIUM MATHEMATICAL SPACE, IDEOGRAPHIC SPACE.
  case 0x00A0, 0x1680, 0x2000...0x200A, 0x202F, 0x205F, 0x3000: true
  // LINE SEPARATOR, PARAGRAPH SEPARATOR, ZERO WIDTH NO-BREAK SPACE.
  case 0x2028, 0x2029, 0xFEFF: true
  default: false
  }
}

extension Collection<UInt16> {
  /// The code units left after removing leading StrWhiteSpace.
  func droppingLeadingStrWhiteSpace() -> SubSequence {
    drop(while: isStrWhiteSpaceChar)
  }
}

extension BidirectionalCollection<UInt16> {
  /// The code units left after removing leading and trailing StrWhiteSpace:
  /// what TrimString ( string, start+end ) leaves.
  func trimmingStrWhiteSpace() -> SubSequence {
    let withoutLeading = drop(while: isStrWhiteSpaceChar)
    guard let last = withoutLeading.lastIndex(where: { !isStrWhiteSpaceChar($0) }) else {
      return withoutLeading
    }
    return withoutLeading[...last]
  }
}
