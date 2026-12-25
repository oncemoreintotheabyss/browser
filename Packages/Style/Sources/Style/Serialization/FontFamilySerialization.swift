import StyleOutput

/// One family of a computed `font-family`.
///
/// A name is written as identifiers when it would parse back as the same
/// family that way (CSS Fonts 4, section 2.1.1), as engines do and WPT
/// expects: `New Century Schoolbook`. Any other name is a string, escaped as
/// CSSOM's "serialize a string" says: `"21st Century"`, `"serif"`.
enum FontFamilySerialization {
  static func family(_ family: FontFamily) -> String {
    switch family {
    case .generic(let generic): generic.rawValue
    case .named(let name): isIdentifiers(name) ? name : string(name)
    }
  }

  private static func isIdentifiers(_ name: String) -> Bool {
    let words = name.split(separator: " ", omittingEmptySubsequences: false)
    return words.allSatisfy { word in
      isIdentifier(word) && !FontProperties.isReservedInFamilyName(String(word))
    }
  }

  /// An identifier that needs no escape: name characters, starting with a
  /// letter, `_`, or a non-ASCII character, after at most one `-`, or with `--`.
  private static func isIdentifier(_ word: Substring) -> Bool {
    guard word.allSatisfy(isNameCharacter) else { return false }
    let rest = word.first == "-" ? word.dropFirst() : word
    guard let first = rest.first else { return false }
    return first == "-" || first == "_" || first.isLetter || !first.isASCII
  }

  private static func isNameCharacter(_ character: Character) -> Bool {
    character == "-" || character == "_" || !character.isASCII
      || character.isASCII && (character.isLetter || character.isNumber)
  }

  private static func string(_ name: String) -> String {
    let escaped = name.replacing("\\", with: "\\\\").replacing("\"", with: "\\\"")
    return "\"" + escaped + "\""
  }
}
