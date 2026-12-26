import CSSParser
import Style
import Testing

/// `grid-template`, parsed into its longhands: `grid-template-rows`, `grid-template-columns`,
/// and `grid-template-areas`, as CSSOM writes their specified values.
struct GridTemplateShorthandTests {
  private func longhands(_ text: String) -> [String]? {
    var parser = CSSSyntaxParser(text)
    let declaration = parser.parseDeclarationList()[0]
    let values = DeclarationParser.parse(declaration).map {
      SpecifiedValueSerialization.value(of: $0.value)
    }
    guard !values.isEmpty, values.allSatisfy({ $0 != nil }) else { return nil }
    return values.compactMap(\.self)
  }

  @Test func noneSetsEveryLonghandToNone() {
    #expect(longhands("grid-template: none") == ["none", "none", "none"])
  }

  @Test func rowsAndColumnsAreSplitAtTheSlash() {
    #expect(longhands("grid-template: [a] 10px / auto") == ["[a] 10px", "auto", "none"])
    #expect(
      longhands("grid-template: none / repeat(2, 1fr)") == ["none", "repeat(2, 1fr)", "none"])
    #expect(longhands("grid-template: 10px") == nil)
    #expect(longhands("grid-template: 10px / 20px / 30px") == nil)
    #expect(longhands("grid-template: / 20px") == nil)
  }

  @Test func areasGiveEachRowASize() {
    #expect(
      longhands("grid-template: \"a b\" 10px \"c d\" / 1fr 2fr")
        == ["10px auto", "1fr 2fr", "\"a b\" \"c d\""])
    #expect(longhands("grid-template: \"a\"") == ["auto", "none", "\"a\""])
  }

  @Test func lineNamesBetweenRowsAreMerged() {
    #expect(
      longhands("grid-template: [a] \"a\" 10px [b] [c] \"b\" [d]")
        == ["[a] 10px [b c] auto [d]", "none", "\"a\" \"b\""])
    #expect(longhands("grid-template: \"a\" [] [] \"b\"") == ["auto auto", "none", "\"a\" \"b\""])
    #expect(
      longhands("grid-template: [t] \"a a\" [b] [m] \"b b\" 1fr [e] / auto 1fr")
        == ["[t] auto [b m] 1fr [e]", "auto 1fr", "\"a a\" \"b b\""])
  }

  @Test func theAreasFormRejectsWhatItsGrammarDoesNot() {
    #expect(longhands("grid-template: \"a\" [a] [b] [c] \"b\"") == nil)
    #expect(longhands("grid-template: \"a\" 10px 20px") == nil)
    #expect(longhands("grid-template: [a] \"a\" / repeat(2, 1fr)") == nil)
    #expect(longhands("grid-template: \"a\" repeat(2, 1fr)") == nil)
    #expect(longhands("grid-template: \"a\" \"b c\"") == nil)
    #expect(longhands("grid-template: \"a\" / none") == nil)
  }
}
