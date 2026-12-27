import CSSParser
import Style
import Testing

/// `content`, written from its component values as CSSOM writes it.
struct ContentSpecifiedSerializationTests {
  private func serialized(_ text: String) -> [String]? {
    var parser = CSSSyntaxParser(text)
    let declaration = parser.parseDeclarationList()[0]
    return ComponentSpecifiedSerialization.longhandValues(
      of: declaration.name, value: declaration.value)
  }

  @Test func predefinedCounterStylesAreMatchedInLowercase() {
    #expect(serialized("content: counter(name, UPPER-ROMAN)") == ["counter(name, upper-roman)"])
    #expect(serialized("content: counter(name, Custom)") == ["counter(name, Custom)"])
  }

  @Test func decimalIsLeftOutAsTheDefault() {
    #expect(serialized("content: counter(counter-name, DECIMAL)") == ["counter(counter-name)"])
    #expect(
      serialized("content: counters(counter-name, \".\", dECiMaL) / \"alt text\"")
        == ["counters(counter-name, \".\") / \"alt text\""])
  }

  @Test func itemsAreWrittenInOrder() {
    #expect(
      serialized("content: OPEN-QUOTE \"hello\" counter(x) close-quote")
        == ["open-quote \"hello\" counter(x) close-quote"])
  }

  @Test func symbolsAreNotWrittenHere() {
    #expect(serialized("content: counter(counter-name, symbols(\"a\"))") == nil)
  }
}
