/// The test of CharacterSetMatcher (22.2.2.7.1): whether a character, canonicalized, is the
/// canonical form of some character of a set, possibly inverted.
struct CharacterTest: Sendable {
  /// How characters are canonicalized before the comparison.
  enum CaseMode: Sendable {
    /// Without `i`: characters are compared as they are.
    case exact
    /// With `i` and `u` or `v`: simple case folding.
    case unicode
    /// With `i` and neither `u` nor `v`: the toUppercase rule.
    case nonUnicode

    init(flags: JSRegExpFlags) {
      if !flags.contains(.ignoreCase) {
        self = .exact
      } else {
        self = flags.isUnicodeMode ? .unicode : .nonUnicode
      }
    }

    var canonicalization: Canonicalization? {
      switch self {
      case .exact: nil
      case .unicode: .unicode
      case .nonUnicode: .nonUnicode
      }
    }

    /// Canonicalize(char).
    func canonicalize(_ character: UInt32) -> UInt32 {
      canonicalization?.canonicalize(character) ?? character
    }
  }

  /// The set, already canonicalized, so a test is one lookup.
  let canonicalSet: CodePointSet

  let isInverted: Bool

  let caseMode: CaseMode

  init(set: CodePointSet, isInverted: Bool, caseMode: CaseMode) {
    canonicalSet = caseMode.canonicalization?.canonicalize(set) ?? set
    self.isInverted = isInverted
    self.caseMode = caseMode
  }

  func matches(_ character: UInt32) -> Bool {
    canonicalSet.contains(caseMode.canonicalize(character)) != isInverted
  }
}
