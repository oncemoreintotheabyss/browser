import CSSParser
import Style
import Testing

/// `grid-auto-flow` as CSSOM writes it: the direction, then `dense`, `row` left out beside it.
struct GridAutoFlowSerializationTests {
  private func serialized(_ text: String) -> [String]? {
    var parser = CSSSyntaxParser(text)
    let declaration = parser.parseDeclarationList()[0]
    return ComponentSpecifiedSerialization.longhandValues(
      of: declaration.name, value: declaration.value)
  }

  @Test func rowIsLeftOutBesideDense() {
    #expect(serialized("grid-auto-flow: DENSE row") == ["dense"])
    #expect(serialized("grid-auto-flow: dense column") == ["column dense"])
    #expect(serialized("grid-auto-flow: row") == ["row"])
  }
}
