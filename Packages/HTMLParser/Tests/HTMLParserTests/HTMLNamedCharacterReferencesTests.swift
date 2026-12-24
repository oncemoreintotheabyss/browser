import HTMLParser
import Testing

@Suite struct HTMLNamedCharacterReferencesTests {
  @Test func looksUpANameWithoutItsSemicolon() {
    #expect(HTMLNamedCharacterReferences.characters(named: "nbsp") == "\u{A0}")
    #expect(HTMLNamedCharacterReferences.characters(named: "NotEqualTilde") == "\u{2242}\u{338}")
  }

  @Test func knowsOnlyNamesThatEndInASemicolon() {
    #expect(HTMLNamedCharacterReferences.characters(named: "nbsp;") == nil)
    #expect(HTMLNamedCharacterReferences.characters(named: "notaname") == nil)
  }
}
