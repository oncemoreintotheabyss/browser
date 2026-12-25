import Style
import StyleOutput
import Testing

/// `overflow-block` and `overflow-inline` resolve through `overflow-y` and `overflow-x`, the
/// physical longhands they map to under the writing mode (CSS Overflow 3, section 2.2).
struct OverflowFlowRelativeTests {
  @Test func overflowBlockIsOverflowYInHorizontalWriting() {
    var style = ComputedStyle()
    style.overflowY = .clip

    #expect(
      ComputedValueSerialization.value(ofFlowRelative: "overflow-block", in: style) == "clip")
  }

  @Test func overflowInlineIsOverflowYInVerticalWriting() {
    var style = ComputedStyle()
    style.writingMode = .verticalLeftToRight
    style.overflowY = .scroll

    #expect(
      ComputedValueSerialization.value(ofFlowRelative: "overflow-inline", in: style) == "scroll")
  }
}
