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

  @Test func textWrapLeavesOutTheLonghandsAtTheirInitialValues() {
    var style = ComputedStyle()
    style.textWrapStyle = .balance

    #expect(ComputedValueSerialization.value(ofShorthand: "text-wrap", in: style) == "balance")
    style.textWrapMode = .noWrap
    #expect(
      ComputedValueSerialization.value(ofShorthand: "text-wrap", in: style) == "nowrap balance")
  }

  @Test func whiteSpaceThatTrimsIsItsLonghandsThatAreNotInitial() {
    var style = ComputedStyle()
    style.whiteSpaceTrim = WhiteSpaceTrim(discardBefore: true, discardInner: true)

    #expect(
      ComputedValueSerialization.value(ofShorthand: "white-space", in: style)
        == "discard-before discard-inner")
    style.whiteSpaceCollapse = .preserve
    style.textWrapMode = .noWrap
    #expect(
      ComputedValueSerialization.value(ofShorthand: "white-space", in: style)
        == "preserve nowrap discard-before discard-inner")
  }

  @Test func theNewLonghandsSerializeAsTheirKeywords() {
    var style = ComputedStyle()
    #expect(ComputedValueSerialization.value(of: .whiteSpaceTrim, in: style) == "none")
    style.whiteSpaceTrim = WhiteSpaceTrim(discardAfter: true)
    style.textWrapStyle = .stable

    #expect(ComputedValueSerialization.value(of: .whiteSpaceTrim, in: style) == "discard-after")
    #expect(ComputedValueSerialization.value(of: .textWrapStyle, in: style) == "stable")
  }

  @Test func textDecorationIsItsLonghandsThatAreNotInitial() {
    var style = ComputedStyle()
    #expect(ComputedValueSerialization.value(ofShorthand: "text-decoration", in: style) == "none")
    style.textDecorationLine = TextDecorationLine(underline: true, overline: true)
    style.textDecorationStyle = .double
    style.textDecorationThickness = .fromFont
    style.textDecorationColor = .absolute(AbsoluteColor(red: 1, green: 0, blue: 0, alpha: 1))

    #expect(
      ComputedValueSerialization.value(ofShorthand: "text-decoration", in: style)
        == "underline overline double from-font rgb(255, 0, 0)")
  }

  @Test func wordWrapIsOverflowWrap() {
    var style = ComputedStyle()
    style.overflowWrap = .breakWord

    #expect(
      ComputedValueSerialization.value(ofShorthand: "word-wrap", in: style) == "break-word")
  }
}
