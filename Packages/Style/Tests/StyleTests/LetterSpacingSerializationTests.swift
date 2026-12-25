import Style
import StyleOutput
import Testing

/// The computed `letter-spacing`: `normal` for no spacing, as engines give it and WPT
/// expects, and the length otherwise.
struct LetterSpacingSerializationTests {
  @Test func noSpacingIsNormal() {
    #expect(ComputedValueSerialization.value(of: .letterSpacing, in: ComputedStyle()) == "normal")
  }

  @Test func spacingIsItsLength() {
    var style = ComputedStyle()
    style.letterSpacing = -20

    #expect(ComputedValueSerialization.value(of: .letterSpacing, in: style) == "-20px")
  }
}
