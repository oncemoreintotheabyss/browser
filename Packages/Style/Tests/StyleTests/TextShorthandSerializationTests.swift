import Style
import StyleOutput
import Testing

/// The resolved values of `white-space`, `text-wrap`, and the `word-wrap` alias, serialized
/// from their longhands as `getComputedStyle()` gives them.
struct TextShorthandSerializationTests {
  @Test func whiteSpaceOfTheInitialLonghandsIsNormal() {
    #expect(
      ComputedValueSerialization.value(ofShorthand: "white-space", in: ComputedStyle())
        == "normal")
  }

  @Test func whiteSpaceThatPreservesWithoutWrappingIsPre() {
    var style = ComputedStyle()
    style.whiteSpaceCollapse = .preserve
    style.textWrapMode = .noWrap

    #expect(ComputedValueSerialization.value(ofShorthand: "white-space", in: style) == "pre")
  }

  @Test func whiteSpaceThatPreservesBreaksIsPreLine() {
    var style = ComputedStyle()
    style.whiteSpaceCollapse = .preserveBreaks

    #expect(
      ComputedValueSerialization.value(ofShorthand: "white-space", in: style) == "pre-line")
  }

  @Test func whiteSpaceWithNoKeywordIsItsLonghands() {
    var style = ComputedStyle()
    style.whiteSpaceCollapse = .preserveBreaks
    style.textWrapMode = .noWrap

    #expect(
      ComputedValueSerialization.value(ofShorthand: "white-space", in: style)
        == "preserve-breaks nowrap")
  }

  @Test func textWrapIsItsMode() {
    var style = ComputedStyle()
    style.textWrapMode = .noWrap

    #expect(ComputedValueSerialization.value(ofShorthand: "text-wrap", in: style) == "nowrap")
  }

  @Test func wordWrapIsOverflowWrap() {
    var style = ComputedStyle()
    style.overflowWrap = .breakWord

    #expect(
      ComputedValueSerialization.value(ofShorthand: "word-wrap", in: style) == "break-word")
  }
}
