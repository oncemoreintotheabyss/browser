import ICU

/// Canonicalize (22.2.2.7.3): how case-insensitive matching compares characters.
///
/// With `u` or `v` a character is mapped by simple case folding (CaseFolding.txt's C and S
/// mappings, which ICU's `u_foldCase` gives). Without either, a code unit is mapped by full
/// uppercasing (`u_strToUpper`), unless that gives more than one code unit or takes a non-ASCII
/// character to ASCII.
struct Canonicalization: Sendable {
  /// The characters that Canonicalize changes, with what each becomes, in ascending order.
  let changes: [(character: UInt32, image: UInt32)]

  /// The characters of `changes`, as a set.
  let changedCharacters: CodePointSet

  private let images: [UInt32: UInt32]

  /// For a pattern with `u` or `v`.
  static let unicode = Canonicalization(
    changes: (0...UInt32(0x10FFFF)).compactMap { character in
      let image = simpleCaseFolding(character)
      return image == character ? nil : (character, image)
    })

  /// For a pattern without `u` or `v`.
  static let nonUnicode = Canonicalization(
    changes: (0...UInt32(0xFFFF)).compactMap { character in
      let image = uppercaseCodeUnit(character)
      return image == character ? nil : (character, image)
    })

  private init(changes: [(character: UInt32, image: UInt32)]) {
    self.changes = changes
    changedCharacters = CodePointSet(values: changes.map(\.character))
    images = Dictionary(uniqueKeysWithValues: changes.map { ($0.character, $0.image) })
  }

  /// Canonicalize(char).
  func canonicalize(_ character: UInt32) -> UInt32 {
    images[character] ?? character
  }

  /// Every character of `set` canonicalized, so that `canonicalize(c)` is in the result exactly
  /// when some character of `set` canonicalizes to it.
  func canonicalize(_ set: CodePointSet) -> CodePointSet {
    let unchanged = set.subtracting(changedCharacters)
    let images = changes.lazy.filter { set.contains($0.character) }.map(\.image)
    return unchanged.union(CodePointSet(values: images))
  }

  /// scf: the simple case folding of a code point.
  static func simpleCaseFolding(_ character: UInt32) -> UInt32 {
    UInt32(u_foldCase(UChar32(character), 0))
  }

  /// The toUppercase rule of Canonicalize for a code unit.
  private static func uppercaseCodeUnit(_ character: UInt32) -> UInt32 {
    guard !(0xD800...0xDFFF).contains(character) else { return character }
    var source = [UChar(character)]
    var destination = [UChar](repeating: 0, count: 4)
    var status = U_ZERO_ERROR
    let length = u_strToUpper(&destination, 4, &source, 1, "", &status)
    guard status.rawValue <= U_ZERO_ERROR.rawValue, length == 1 else { return character }
    let image = UInt32(destination[0])
    return character >= 128 && image < 128 ? character : image
  }
}
