import Style
import StyleOutput
import Testing

/// The resolved values of `grid-row`, `grid-column`, and `grid-area`, serialized from
/// their longhands as `getComputedStyle()` gives them: a line left `auto` at the end is
/// left out.
struct GridShorthandSerializationTests {
  @Test func autoPlacementIsAuto() {
    let style = ComputedStyle()

    #expect(ComputedValueSerialization.value(ofShorthand: "grid-row", in: style) == "auto")
    #expect(ComputedValueSerialization.value(ofShorthand: "grid-column", in: style) == "auto")
    #expect(ComputedValueSerialization.value(ofShorthand: "grid-area", in: style) == "auto")
  }

  @Test func anAutoEndIsLeftOut() {
    var style = ComputedStyle()
    style.gridRowStart = .line(10)

    #expect(ComputedValueSerialization.value(ofShorthand: "grid-row", in: style) == "10")
    #expect(ComputedValueSerialization.value(ofShorthand: "grid-area", in: style) == "10")
  }

  @Test func bothLinesAreWrittenWhenTheEndIsSet() {
    var style = ComputedStyle()
    style.gridColumnEnd = .span(2)
    style.gridRowStart = .line(1)

    #expect(
      ComputedValueSerialization.value(ofShorthand: "grid-column", in: style) == "auto / span 2")
    #expect(
      ComputedValueSerialization.value(ofShorthand: "grid-area", in: style)
        == "1 / auto / auto / span 2")
  }

  @Test func otherNamesHaveNoShorthandValue() {
    #expect(ComputedValueSerialization.value(ofShorthand: "margin", in: ComputedStyle()) == nil)
  }
}
