/// A CharSet (22.2.2.1): a set of characters and, with `v`, of strings.
///
/// A string of exactly one character is kept as a character, so the strings are only those of
/// another length, the empty string included.
struct CharSet: Sendable, Hashable {
  var characters: CodePointSet
  var strings: Set<[UInt32]>

  init(characters: CodePointSet = CodePointSet(), strings: Set<[UInt32]> = []) {
    self.characters = characters
    self.strings = []
    for string in strings {
      insert(string)
    }
  }

  /// Adds a string, as a character if it has one.
  mutating func insert(_ string: [UInt32]) {
    if string.count == 1 {
      characters = characters.union(CodePointSet(values: string))
    } else {
      strings.insert(string)
    }
  }

  func union(_ other: CharSet) -> CharSet {
    CharSet(characters: characters.union(other.characters), strings: strings.union(other.strings))
  }

  func intersection(_ other: CharSet) -> CharSet {
    CharSet(
      characters: characters.intersection(other.characters),
      strings: strings.intersection(other.strings))
  }

  func subtracting(_ other: CharSet) -> CharSet {
    CharSet(
      characters: characters.subtracting(other.characters),
      strings: strings.subtracting(other.strings))
  }
}
