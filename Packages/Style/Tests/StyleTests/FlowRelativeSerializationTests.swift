import Style
import StyleOutput
import Testing

/// The resolved values of the flow-relative longhands: those of the physical longhands they
/// map to under the element's writing mode and direction.
struct FlowRelativeSerializationTests {
  @Test func insetBlockStartIsTopInHorizontalWriting() {
    var style = ComputedStyle()
    style.top = .length(pixels: 5)

    #expect(
      ComputedValueSerialization.value(ofFlowRelative: "inset-block-start", in: style) == "5px")
  }

  @Test func marginInlineStartIsRightRightToLeft() {
    var style = ComputedStyle()
    style.direction = .rightToLeft
    style.marginRight = .length(pixels: 7)

    #expect(
      ComputedValueSerialization.value(ofFlowRelative: "margin-inline-start", in: style) == "7px")
  }

  @Test func blockSizeIsWidthInVerticalWriting() {
    var style = ComputedStyle()
    style.writingMode = .verticalRightToLeft
    style.width = .length(pixels: 9)

    #expect(ComputedValueSerialization.value(ofFlowRelative: "block-size", in: style) == "9px")
  }

  @Test func marginBlockOfEqualSidesIsOneValue() {
    var style = ComputedStyle()
    style.marginTop = .length(pixels: 3)
    style.marginBottom = .length(pixels: 3)

    #expect(ComputedValueSerialization.value(ofFlowRelative: "margin-block", in: style) == "3px")
  }

  @Test func insetInlineIsStartThenEnd() {
    var style = ComputedStyle()
    style.left = .length(pixels: 1)

    #expect(
      ComputedValueSerialization.value(ofFlowRelative: "inset-inline", in: style) == "1px auto")
  }

  @Test func borderBlockWidthIsTopThenBottom() {
    var style = ComputedStyle()
    style.borderTopWidth = 2

    #expect(
      ComputedValueSerialization.value(ofFlowRelative: "border-block-width", in: style)
        == "2px 0px")
  }

  @Test func currentColorResolvesToTheColor() {
    var style = ComputedStyle()
    style.color = AbsoluteColor(red: 0, green: 1, blue: 0, alpha: 1)
    style.borderTopColor = .currentColor
    style.borderBottomColor = .absolute(AbsoluteColor(red: 0, green: 1, blue: 0, alpha: 1))

    #expect(
      ComputedValueSerialization.value(ofFlowRelative: "border-block-start-color", in: style)
        == "rgb(0, 255, 0)")
    #expect(
      ComputedValueSerialization.value(ofFlowRelative: "border-block-color", in: style)
        == "rgb(0, 255, 0)")
  }

  @Test func physicalPairsHaveNoFlowRelativeValue() {
    #expect(ComputedValueSerialization.value(ofFlowRelative: "gap", in: ComputedStyle()) == nil)
  }

  @Test func physicalNamesHaveNoFlowRelativeValue() {
    #expect(ComputedValueSerialization.value(ofFlowRelative: "top", in: ComputedStyle()) == nil)
  }
}
