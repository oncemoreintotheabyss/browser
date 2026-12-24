import Style
import StyleOutput
import Testing

/// The resolved values of `flex` and `flex-flow`, serialized from their longhands as
/// `getComputedStyle()` gives them: every longhand written, in the shorthand's order.
struct FlexShorthandSerializationTests {
  @Test func flexIsGrowShrinkAndBasis() {
    var style = ComputedStyle()
    style.flexGrow = 2
    style.flexShrink = 0.5

    #expect(ComputedValueSerialization.value(ofShorthand: "flex", in: style) == "2 0.5 auto")
  }

  @Test func initialFlexIsWrittenOut() {
    #expect(
      ComputedValueSerialization.value(ofShorthand: "flex", in: ComputedStyle()) == "0 1 auto")
  }

  @Test func flexFlowIsDirectionAndWrap() {
    var style = ComputedStyle()
    style.flexDirection = .column
    style.flexWrap = .wrapReverse

    #expect(
      ComputedValueSerialization.value(ofShorthand: "flex-flow", in: style)
        == "column wrap-reverse")
  }

  @Test func initialFlexFlowIsWrittenOut() {
    #expect(
      ComputedValueSerialization.value(ofShorthand: "flex-flow", in: ComputedStyle())
        == "row nowrap")
  }
}
