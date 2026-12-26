import CSSParser
import Style
import Testing

/// `grid`, parsed into its longhands (`grid-template-rows`, `grid-template-columns`,
/// `grid-template-areas`, `grid-auto-rows`, `grid-auto-columns`, `grid-auto-flow`) and written
/// back from them.
struct GridShorthandTests {
  private func longhands(_ text: String) -> [String]? {
    var parser = CSSSyntaxParser(text)
    let declaration = parser.parseDeclarationList()[0]
    let values = DeclarationParser.parse(declaration).map {
      SpecifiedValueSerialization.value(of: $0.value)
    }
    guard !values.isEmpty, values.allSatisfy({ $0 != nil }) else { return nil }
    return values.compactMap(\.self)
  }

  private func shorthand(_ values: [String]) -> String? {
    let names = [
      "grid-template-rows", "grid-template-columns", "grid-template-areas", "grid-auto-rows",
      "grid-auto-columns", "grid-auto-flow",
    ]
    return SpecifiedValueSerialization.shorthandValue(
      of: "grid", longhands: Dictionary(uniqueKeysWithValues: zip(names, values)))
  }

  @Test func aTemplateResetsTheAutoLonghands() {
    #expect(
      longhands("grid: \"a\" 10px / 1fr")
        == ["10px", "1fr", "\"a\"", "auto", "auto", "row"])
    #expect(longhands("grid: none") == ["none", "none", "none", "auto", "auto", "row"])
  }

  @Test func autoFlowOnTheColumnsSideFlowsByColumn() {
    #expect(
      longhands("grid: 100px / dense auto-flow 50px")
        == ["100px", "none", "none", "auto", "50px", "column dense"])
    #expect(
      longhands("grid: auto-flow / 10px") == ["none", "10px", "none", "auto", "auto", "row"])
  }

  @Test func autoFlowRejectsWhatItsGrammarDoesNot() {
    #expect(longhands("grid: auto-flow 100px") == nil)
    #expect(longhands("grid: auto-flow / auto-flow") == nil)
    #expect(longhands("grid: dense / 10px") == nil)
    #expect(longhands("grid: auto-flow repeat(2, 1fr) / 10px") == nil)
  }

  @Test func initialAutoLonghandsWriteTheTemplate() {
    #expect(shorthand(["none", "100px", "none", "auto", "auto", "row"]) == "none / 100px")
    #expect(shorthand(["auto", "none", "\"a\"", "auto", "auto", "row"]) == "\"a\"")
  }

  @Test func autoFlowIsWrittenOnItsSide() {
    #expect(
      shorthand(["100px", "none", "none", "auto", "50px", "column dense"])
        == "100px / auto-flow dense 50px")
    #expect(
      shorthand(["none", "100px", "none", "1fr", "auto", "dense"]) == "auto-flow dense 1fr / 100px")
    #expect(shorthand(["none", "100px", "none", "1fr", "auto", "row"]) == "auto-flow 1fr / 100px")
  }

  @Test func whatNeitherFormWritesIsEmpty() {
    #expect(shorthand(["30px", "50px", "none", "auto", "auto", "column"]) == "")
    #expect(shorthand(["none", "100px", "\"a\"", "1fr", "auto", "row"]) == "")
    #expect(shorthand(["none", "100px", "none", "1fr", "2fr", "row"]) == "")
  }
}
