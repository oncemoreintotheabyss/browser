/// CompileToCharSet (22.2.2.9) and CompileCharacterClass (22.2.2.8) under one set of flags.
struct CharSetCompiler {
  /// The flags in effect where the class is: modifiers may have changed `i`.
  let flags: JSRegExpFlags

  private var isUnicodeSetsMode: Bool { flags.contains(.unicodeSets) }
  private var ignoresCase: Bool { flags.contains(.ignoreCase) }

  /// AllCharacters (22.2.2.9.4).
  var allCharacters: CodePointSet {
    if isUnicodeSetsMode && ignoresCase {
      return Canonicalization.unicode.changedCharacters.complement(maximum: 0x10FFFF)
    }
    return CodePointSet([0...(flags.isUnicodeMode ? 0x10FFFF : 0xFFFF)])
  }

  /// CompileCharacterClass: the class's CharSet, and whether the matcher inverts it. Only a
  /// negated class without `v` is inverted; with `v` the complement is taken here.
  func compile(_ characterClass: JSRegExpCharacterClass) -> (elements: CharSet, isInverted: Bool) {
    let contents = compileContents(characterClass)
    guard characterClass.isNegated else { return (contents, false) }
    return isUnicodeSetsMode ? (complement(contents), false) : (contents, true)
  }

  /// CompileToCharSet of a CharacterClassEscape.
  func compile(_ escape: JSRegExpClassEscape) -> CharSet {
    switch escape {
    case .digit: CharSet(characters: CodePointSet([0x30...0x39]))
    case .notDigit: complement(compile(.digit))
    case .whiteSpace: CharSet(characters: CharacterClasses.whiteSpace)
    case .notWhiteSpace: complement(compile(.whiteSpace))
    case .word: maybeSimpleCaseFolding(CharSet(characters: CharacterClasses.word(flags: flags)))
    case .notWord: complement(compile(.word))
    case .property(let property): maybeSimpleCaseFolding(PropertyElements.elements(of: property))
    case .notProperty(let property): complement(compile(.property(property)))
    }
  }

  /// CompileToCharSet of a ClassContents: its operands combined by its operation.
  private func compileContents(_ characterClass: JSRegExpCharacterClass) -> CharSet {
    let operands = characterClass.operands.map(compile)
    guard var result = operands.first else { return CharSet() }
    for operand in operands.dropFirst() {
      switch characterClass.operation {
      case .union: result = result.union(operand)
      case .intersection: result = result.intersection(operand)
      case .subtraction: result = result.subtracting(operand)
      }
    }
    return result
  }

  /// CompileToCharSet of one operand. A nested class is not folded again: its own operands are.
  private func compile(_ operand: JSRegExpClassOperand) -> CharSet {
    switch operand {
    case .character(let value):
      maybeSimpleCaseFolding(CharSet(characters: CodePointSet([value...value])))
    case .range(let lower, let upper):
      maybeSimpleCaseFolding(CharSet(characters: CodePointSet([lower...upper])))
    case .escape(let escape): compile(escape)
    case .nestedClass(let nested): compile(nested).elements
    case .strings(let strings): maybeSimpleCaseFolding(CharSet(strings: Set(strings)))
    }
  }

  /// CharacterComplement (22.2.2.9.6). A complement never has strings.
  func complement(_ elements: CharSet) -> CharSet {
    CharSet(characters: allCharacters.subtracting(elements.characters))
  }

  /// MaybeSimpleCaseFolding (22.2.2.9.5): with `v` and `i`, every character of every element
  /// replaced by its simple case folding.
  private func maybeSimpleCaseFolding(_ elements: CharSet) -> CharSet {
    guard isUnicodeSetsMode && ignoresCase else { return elements }
    let folding = Canonicalization.unicode
    return CharSet(
      characters: folding.canonicalize(elements.characters),
      strings: Set(elements.strings.map { $0.map(folding.canonicalize) }))
  }
}
