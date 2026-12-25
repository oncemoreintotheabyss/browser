import Style
import StyleOutput
import Testing

/// The resolved value of the `font` shorthand, serialized from its longhands as
/// `getComputedStyle()` gives it.
struct FontShorthandSerializationTests {
  @Test func fontOfTheInitialLonghandsIsTheSizeAndFamily() {
    var style = ComputedStyle()
    style.fontFamily = [.generic(.serif)]

    #expect(ComputedValueSerialization.value(ofShorthand: "font", in: style) == "16px serif")
  }

  @Test func fontWritesTheStyleWeightWidthAndLineHeightThatAreNotNormal() {
    var style = ComputedStyle()
    style.fontFamily = [.generic(.serif)]
    style.fontStyle = .italic
    style.fontWeight = 700
    style.fontStretch = 75
    style.lineHeight = .length(pixels: 20)

    #expect(
      ComputedValueSerialization.value(ofShorthand: "font", in: style)
        == "italic 700 condensed 16px / 20px serif")
  }

  @Test func fontWritesALineHeightNumberAsItsUsedLength() {
    var style = ComputedStyle()
    style.fontFamily = [.generic(.serif)]
    style.lineHeight = .number(1.5)

    #expect(
      ComputedValueSerialization.value(ofShorthand: "font", in: style) == "16px / 24px serif")
  }

  @Test func anObliqueOfNoAngleIsNormal() {
    var style = ComputedStyle()
    style.fontFamily = [.generic(.serif)]
    style.fontStyle = .oblique(degrees: 0)

    #expect(ComputedValueSerialization.value(of: .fontStyle, in: style) == "normal")
    #expect(ComputedValueSerialization.value(ofShorthand: "font", in: style) == "16px serif")
  }

  @Test func fontWidthIsTheNameOfFontStretch() {
    var style = ComputedStyle()
    style.fontStretch = 75

    #expect(ComputedValueSerialization.value(ofShorthand: "font-width", in: style) == "75%")
  }

  @Test func fontOfAWidthWithNoKeywordIsEmpty() {
    var style = ComputedStyle()
    style.fontStretch = 80

    #expect(ComputedValueSerialization.value(ofShorthand: "font", in: style) == "")
  }
}
