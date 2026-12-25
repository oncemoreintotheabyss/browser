import Style
import StyleOutput
import Testing

/// The resolved values of the longhands, as `getComputedStyle()` gives them.
struct ResolvedValueSerializationTests {
  @Test func currentColorIsTheUsedColor() {
    var style = ComputedStyle()
    style.color = AbsoluteColor(red: 0, green: 1, blue: 0, alpha: 1)
    style.borderTopColor = .currentColor

    #expect(
      ComputedValueSerialization.resolvedValue(of: .borderTopColor, in: style)
        == "rgb(0, 255, 0)")
  }

  @Test func aLineHeightNumberIsItsUsedLength() {
    var style = ComputedStyle()
    style.fontSize = 40
    style.lineHeight = .number(2)

    #expect(ComputedValueSerialization.resolvedValue(of: .lineHeight, in: style) == "80px")
  }

  @Test func otherValuesAreComputed() {
    #expect(ComputedValueSerialization.resolvedValue(of: .display, in: ComputedStyle()) == "inline")
  }
}
