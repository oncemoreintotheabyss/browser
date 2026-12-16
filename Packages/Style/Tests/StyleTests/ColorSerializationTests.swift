import CSSParser
import Style
import Testing

/// `ColorSerialization` given a color scheme, which `light-dark()` needs:
/// without one it is not known while parsing.
struct ColorSerializationTests {
  @Test(arguments: [
    (ColorScheme?.none, String?.none),
    (.light, "color(srgb 1 1 1)"),
    (.dark, "color(srgb 0 0 0)"),
  ])
  func lightDarkIsTheColorOfTheScheme(colorScheme: ColorScheme?, expected: String?) {
    var parser = CSSSyntaxParser("light-dark(white, black)")
    let value = parser.parseComponentValue()

    let serialization = value.flatMap {
      ColorSerialization.serialization(of: $0, colorScheme: colorScheme)
    }

    #expect(serialization == expected)
  }
}
