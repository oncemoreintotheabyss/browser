import CSSParser
import Testing

/// What a grammar built on component values reads from each one.
struct ComponentValueTests {
  @Test
  func tokenKindIsTheKindOfAPreservedToken() {
    var parser = CSSSyntaxParser("a f() [b]")
    let values = parser.parseComponentValueList()
    #expect(values.map(\.tokenKind) == [.identifier("a"), .whitespace, nil, .whitespace, nil])
    #expect(values.map(\.isWhitespace) == [false, true, false, true, false])
  }
}
