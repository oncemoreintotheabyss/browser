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

  @Test func otherValuesAreComputed() {
    #expect(ComputedValueSerialization.resolvedValue(of: .display, in: ComputedStyle()) == "inline")
  }
}
