import CSSParser
import Style
import Testing

/// Specified values written from a declaration's component values, for the values whose parsed
/// form loses what CSSOM writes.
struct ComponentSpecifiedSerializationTests {
  private func serialized(_ text: String) -> [String]? {
    var parser = CSSSyntaxParser(text)
    let declaration = parser.parseDeclarationList()[0]
    return ComponentSpecifiedSerialization.longhandValues(
      of: declaration.name, value: declaration.value)
  }

  @Test func namedColorsKeepTheirKeywordInLowercase() {
    #expect(serialized("background-color: Teal") == ["teal"])
    #expect(serialized("background-color: currentColor") == ["currentcolor"])
  }

  @Test func otherColorsAreWrittenAsTheirDeclaredValue() {
    #expect(serialized("background-color: #00FF00") == ["rgb(0, 255, 0)"])
    #expect(serialized("background-color: rgb(100%, 100%, 0%)") == ["rgb(255, 255, 0)"])
  }

  @Test func eachSideOfAShorthandIsWrittenFromItsComponent() {
    #expect(serialized("border-block-color: #234") == ["rgb(34, 51, 68)", "rgb(34, 51, 68)"])
    #expect(serialized("inset-block: calc(10px - 0.5em) -20%") == ["calc(-0.5em + 10px)", "-20%"])
    #expect(serialized("margin: 1px 2PX 3px") == ["1px", "2px", "3px", "2px"])
  }

  @Test func shadowsAreColorThenLengthsThenInset() {
    #expect(serialized("box-shadow: inset 4px -4px 0 green") == ["green 4px -4px 0px inset"])
    #expect(
      serialized("box-shadow: inset 1px -2px, -3px 4px red") == ["1px -2px inset, red -3px 4px"])
    #expect(serialized("box-shadow: NONE") == ["none"])
  }

  @Test func aValueWithAFunctionThisCannotWriteHasNoSerialization() {
    #expect(serialized("width: fit-content(10%)") == nil)
  }
}
