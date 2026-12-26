import CSSParser
import Style
import Testing

/// `grid-row`, `grid-column`, `grid-area`, and their longhands, as CSSOM writes their specified
/// values.
struct GridLineSpecifiedSerializationTests {
  private func longhands(_ text: String) -> [String]? {
    var parser = CSSSyntaxParser(text)
    let declaration = parser.parseDeclarationList()[0]
    let values = DeclarationParser.parse(declaration).map {
      SpecifiedValueSerialization.value(of: $0.value)
    }
    return values.allSatisfy { $0 != nil } ? values.compactMap(\.self) : nil
  }

  private func shorthand(_ name: String, _ values: [String]) -> String? {
    let names =
      switch name {
      case "grid-area": ["grid-row-start", "grid-column-start", "grid-row-end", "grid-column-end"]
      case "grid-row": ["grid-row-start", "grid-row-end"]
      default: ["grid-column-start", "grid-column-end"]
      }
    return SpecifiedValueSerialization.shorthandValue(
      of: name, longhands: Dictionary(uniqueKeysWithValues: zip(names, values)))
  }

  @Test func aLineIsWrittenSpanFirstWithoutAPlusSign() {
    #expect(longhands("grid-column-start: +90") == ["90"])
    #expect(longhands("grid-row-end: 2 SpAn") == ["span 2"])
    #expect(longhands("grid-column: AuTo") == ["auto", "auto"])
    #expect(longhands("grid-area: 1 / 2 / 3 / 4") == ["1", "2", "3", "4"])
  }

  @Test func trailingAutoLinesAreLeftOut() {
    #expect(shorthand("grid-row", ["1", "auto"]) == "1")
    #expect(shorthand("grid-column", ["span 5", "2"]) == "span 5 / 2")
    #expect(shorthand("grid-area", ["1", "auto", "2", "auto"]) == "1 / auto / 2")
    #expect(shorthand("grid-area", ["auto", "auto", "auto", "auto"]) == "auto")
    #expect(shorthand("grid-area", ["auto", "auto", "auto", "-1"]) == "auto / auto / auto / -1")
  }

  @Test func namedLinesAreWrittenNumberThenName() {
    #expect(longhands("grid-row-end: i 2 SpAn") == ["span 2 i"])
    #expect(longhands("grid-column-start: span 1 i") == ["span i"])
    #expect(longhands("grid-row-start: +90 -a-") == ["90 -a-"])
    #expect(longhands("grid-area: a / b") == ["a", "b", "a", "b"])
  }

  @Test func aLineCopyingALoneNameIsLeftOut() {
    #expect(shorthand("grid-area", ["auto", "i", "auto", "i"]) == "auto / i")
    #expect(shorthand("grid-area", ["1", "i", "2", "auto"]) == "1 / i / 2 / auto")
    #expect(shorthand("grid-row", ["i", "auto"]) == "i / auto")
    #expect(shorthand("grid-column", ["\\31 st", "\\31 st"]) == "\\31 st")
  }
}
