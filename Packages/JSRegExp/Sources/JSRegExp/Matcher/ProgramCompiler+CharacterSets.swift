/// CompileAtom for the atoms that read characters: a PatternCharacter or CharacterEscape, `.`, a
/// CharacterClass, and a CharacterClassEscape (22.2.2.7), and CompileAssertion's simple cases.
extension ProgramCompiler {
  /// The CharSet an atom reads from, and whether the matcher inverts it; nil for other atoms.
  func elements(of node: JSRegExpNode, flags: JSRegExpFlags) -> (CharSet, isInverted: Bool)? {
    let compiler = CharSetCompiler(flags: flags)
    switch node {
    case .character(let value):
      return (CharSet(characters: CodePointSet([value...value])), false)
    case .dot:
      var characters = compiler.allCharacters
      if !flags.contains(.dotAll) {
        characters = characters.subtracting(CharacterClasses.lineTerminators)
      }
      return (CharSet(characters: characters), false)
    case .characterClass(let characterClass):
      let (elements, isInverted) = compiler.compile(characterClass)
      return (elements, isInverted)
    case .classEscape(let escape):
      return (compiler.compile(escape), false)
    default:
      return nil
    }
  }

  /// The test of an atom that always reads exactly one character, or nil if it may read a string.
  func singleCharacterTest(_ node: JSRegExpNode, flags: JSRegExpFlags) -> CharacterTest? {
    guard let (elements, isInverted) = elements(of: node, flags: flags), elements.strings.isEmpty
    else { return nil }
    return CharacterTest(
      set: elements.characters, isInverted: isInverted,
      caseMode: CharacterTest.CaseMode(flags: flags))
  }

  /// CharacterSetMatcher, or with strings in the set (only with `v`) the alternatives CompileAtom
  /// builds: each string longest first, then the single characters, then the empty string.
  mutating func emitCharacterSet(_ node: JSRegExpNode, flags: JSRegExpFlags, isBackward: Bool) {
    guard let (elements, isInverted) = elements(of: node, flags: flags) else { return }
    let caseMode = CharacterTest.CaseMode(flags: flags)
    let singles = CharacterTest(
      set: elements.characters, isInverted: isInverted, caseMode: caseMode)
    guard !elements.strings.isEmpty else {
      instructions.append(.character(singles, isBackward: isBackward))
      return
    }
    let sequences = elements.strings.filter { !$0.isEmpty }.sorted {
      $0.count != $1.count ? $0.count > $1.count : $0.lexicographicallyPrecedes($1)
    }
    let hasEmpty = elements.strings.contains([])
    emitAlternatives(sequences.count + (hasEmpty ? 2 : 1)) { compiler, index in
      guard index <= sequences.count else { return }
      guard index < sequences.count else {
        compiler.instructions.append(.character(singles, isBackward: isBackward))
        return
      }
      let characters = isBackward ? sequences[index].reversed() : sequences[index]
      for character in characters {
        let test = CharacterTest(
          set: CodePointSet([character...character]), isInverted: false, caseMode: caseMode)
        compiler.instructions.append(.character(test, isBackward: isBackward))
      }
    }
  }

  /// CompileAssertion of `^`, `$`, `\b`, or `\B` under `flags`.
  func test(_ assertion: JSRegExpAssertion, flags: JSRegExpFlags) -> AssertionTest {
    let isMultiline = flags.contains(.multiline)
    switch assertion {
    case .start: return .start(isMultiline: isMultiline)
    case .end: return .end(isMultiline: isMultiline)
    case .wordBoundary:
      return .wordBoundary(isNegated: false, wordCharacters: CharacterClasses.word(flags: flags))
    case .notWordBoundary:
      return .wordBoundary(isNegated: true, wordCharacters: CharacterClasses.word(flags: flags))
    }
  }
}
