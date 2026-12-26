import CSSParser
import Style
import Testing

/// `list-style`, written into its longhands and back, as CSSOM writes it.
struct ListStyleSpecifiedSerializationTests {
  private func serialized(_ text: String) -> [String]? {
    var parser = CSSSyntaxParser(text)
    let declaration = parser.parseDeclarationList()[0]
    return ComponentSpecifiedSerialization.longhandValues(
      of: declaration.name, value: declaration.value)
  }

  private func shorthand(position: String, type: String) -> String? {
    SpecifiedValueSerialization.shorthandValue(
      of: "list-style", longhands: ["list-style-position": position, "list-style-type": type])
  }

  @Test func setsThePositionAndTheTypeWithTheRestInitial() {
    #expect(serialized("list-style: INSIDE") == ["inside", "disc"])
    #expect(serialized("list-style: none none inside") == ["inside", "none"])
    #expect(serialized("list-style: Square") == ["outside", "square"])
    #expect(serialized("list-style: \"-\" inside") == ["inside", "\"-\""])
  }

  @Test func isWrittenWithoutItsInitialValues() {
    #expect(shorthand(position: "outside", type: "disc") == "outside")
    #expect(shorthand(position: "inside", type: "disc") == "inside")
    #expect(shorthand(position: "inside", type: "none") == "inside none")
    #expect(shorthand(position: "outside", type: "square") == "square")
  }

  @Test func aSecondPositionKeywordIsACounterStyleName() {
    #expect(serialized("list-style: outside outside") == ["outside", "outside"])
    #expect(shorthand(position: "outside", type: "outside") == "outside outside")
  }
}
