/// The fixed character sets of the pattern semantics.
enum CharacterClasses {
  /// LineTerminator (12.3): LF, CR, LS, and PS.
  static let lineTerminators = CodePointSet(values: [0x0A, 0x0D, 0x2028, 0x2029])

  /// WhiteSpace (12.2) and LineTerminator, for `\s` (22.2.2.9): TAB, VT, FF, ZWNBSP, and every
  /// Space_Separator (USP), plus the line terminators.
  static let whiteSpace = CodePointSet(values: [0x09, 0x0B, 0x0C, 0xFEFF])
    .union(ICUProperties.generalCategory("Space_Separator"))
    .union(lineTerminators)

  /// The ASCII word characters: `a-z`, `A-Z`, `0-9`, and `_`.
  static let basicWordCharacters = CodePointSet([
    0x30...0x39, 0x41...0x5A, 0x5F...0x5F, 0x61...0x7A,
  ])

  /// WordCharacters (22.2.2.9.3): the basic word characters, and with `u` or `v` and `i` the
  /// characters that canonicalize to one of them (U+017F and U+212A).
  static func word(flags: JSRegExpFlags) -> CodePointSet {
    guard flags.isUnicodeMode && flags.contains(.ignoreCase) else { return basicWordCharacters }
    let extra = Canonicalization.unicode.changes.filter {
      basicWordCharacters.contains($0.image)
    }
    return basicWordCharacters.union(CodePointSet(values: extra.map(\.character)))
  }
}
