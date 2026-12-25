import Style
import StyleOutput
import Testing

/// The resolved values of the side and pair shorthands, serialized from their longhands as
/// `getComputedStyle()` gives them: in the shortest form that sets every longhand.
struct BoxShorthandSerializationTests {
  @Test func marginOfFourEqualSidesIsOneValue() {
    #expect(ComputedValueSerialization.value(ofShorthand: "margin", in: ComputedStyle()) == "0px")
  }

  @Test func marginLeavesOutTheSidesThatCopyAnother() {
    var style = ComputedStyle()
    style.marginTop = .length(pixels: 1)
    style.marginRight = .length(pixels: 2)
    style.marginBottom = .length(pixels: 3)
    style.marginLeft = .length(pixels: 2)

    #expect(ComputedValueSerialization.value(ofShorthand: "margin", in: style) == "1px 2px 3px")
  }

  @Test func borderColorIsItsSidesResolvedColors() {
    var style = ComputedStyle()
    style.color = AbsoluteColor(red: 0, green: 0, blue: 1, alpha: 1)
    style.borderTopColor = .absolute(AbsoluteColor(red: 1, green: 0, blue: 0, alpha: 1))

    #expect(
      ComputedValueSerialization.value(ofShorthand: "border-color", in: style)
        == "rgb(255, 0, 0) rgb(0, 0, 255) rgb(0, 0, 255)")
  }

  @Test func paddingOfTwoPairsIsTwoValues() {
    var style = ComputedStyle()
    style.paddingTop = .length(pixels: 1)
    style.paddingBottom = .length(pixels: 1)

    #expect(ComputedValueSerialization.value(ofShorthand: "padding", in: style) == "1px 0px")
  }

  @Test func insetOfFourDifferentSidesIsFourValues() {
    var style = ComputedStyle()
    style.top = .length(pixels: 1)
    style.right = .length(pixels: 2)
    style.bottom = .length(pixels: 3)

    #expect(
      ComputedValueSerialization.value(ofShorthand: "inset", in: style) == "1px 2px 3px auto")
  }

  @Test func gapOfEqualGapsIsOneValue() {
    #expect(ComputedValueSerialization.value(ofShorthand: "gap", in: ComputedStyle()) == "normal")
  }

  @Test func gridGapIsRowGapThenColumnGap() {
    var style = ComputedStyle()
    style.rowGap = .lengthPercentage(.length(pixels: 10))

    #expect(
      ComputedValueSerialization.value(ofShorthand: "grid-gap", in: style) == "10px normal")
  }

  @Test func overflowIsXThenY() {
    var style = ComputedStyle()
    style.overflowX = .clip
    style.overflowY = .auto

    #expect(ComputedValueSerialization.value(ofShorthand: "overflow", in: style) == "clip auto")
  }

  @Test func placeItemsOfEqualAlignmentsIsOneValue() {
    var style = ComputedStyle()
    style.alignItems = ItemAlignment(.center)
    style.justifyItems = ItemAlignment(.center)

    #expect(ComputedValueSerialization.value(ofShorthand: "place-items", in: style) == "center")
  }

  @Test func placeContentIsAlignThenJustify() {
    var style = ComputedStyle()
    style.alignContent = ContentDistribution(.center)

    #expect(
      ComputedValueSerialization.value(ofShorthand: "place-content", in: style)
        == "center normal")
  }

  @Test func placeSelfIsAlignThenJustify() {
    var style = ComputedStyle()
    style.justifySelf = ItemAlignment(.end, overflow: .safe)

    #expect(
      ComputedValueSerialization.value(ofShorthand: "place-self", in: style) == "auto safe end")
  }
}
