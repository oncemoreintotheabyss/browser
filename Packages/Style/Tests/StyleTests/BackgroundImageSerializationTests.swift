import CSSParser
import Style
import Testing

/// `background-image` as `element.style` writes it: each gradient in its canonical form, with
/// the parts at their defaults left out, as browsers write it.
struct BackgroundImageSerializationTests {
  private func serialized(_ text: String) -> String? {
    var parser = CSSSyntaxParser("background-image: " + text)
    let declaration = parser.parseDeclarationList()[0]
    return ComponentSpecifiedSerialization.longhandValues(
      of: declaration.name, value: declaration.value)?.first
  }

  @Test func linearGradientsWriteTheirSidesHorizontalFirst() {
    #expect(
      serialized("linear-gradient(to top left, red, blue)")
        == "linear-gradient(to left top, red, blue)")
    #expect(
      serialized("linear-gradient(to top, red, blue)") == "linear-gradient(to top, red, blue)")
    #expect(
      serialized("linear-gradient(10DEG, red 0%, 25%, blue)")
        == "linear-gradient(10deg, red 0%, 25%, blue)")
  }

  @Test func aZeroStopPositionIsInPixels() {
    #expect(serialized("linear-gradient(red 0, blue)") == "linear-gradient(red 0px, blue)")
    #expect(
      serialized("linear-gradient(#F00 0 10px)") == "linear-gradient(rgb(255, 0, 0) 0px 10px)")
  }

  @Test func radialGradientsLeaveOutTheDefaultShapeAndSize() {
    #expect(
      serialized("radial-gradient(farthest-corner, red, blue)") == "radial-gradient(red, blue)")
    #expect(serialized("radial-gradient(ellipse, red, blue)") == "radial-gradient(red, blue)")
    #expect(
      serialized("radial-gradient(ellipse closest-side, red, blue)")
        == "radial-gradient(closest-side, red, blue)")
    #expect(
      serialized("radial-gradient(ellipse 10px 20px, red, blue)")
        == "radial-gradient(10px 20px, red, blue)")
    #expect(
      serialized("radial-gradient(circle farthest-corner, red, blue)")
        == "radial-gradient(circle, red, blue)")
    #expect(
      serialized("radial-gradient(closest-side circle, red, blue)")
        == "radial-gradient(circle closest-side, red, blue)")
    #expect(
      serialized("radial-gradient(circle 10px, red, blue)") == "radial-gradient(10px, red, blue)")
  }

  @Test func gradientPositionsAreHorizontalThenVertical() {
    #expect(
      serialized("radial-gradient(at bottom 10% right 20%, red, blue)")
        == "radial-gradient(at right 20% bottom 10%, red, blue)")
    #expect(
      serialized("radial-gradient(circle closest-side at top left, red, blue)")
        == "radial-gradient(circle closest-side at left top, red, blue)")
    #expect(
      serialized("conic-gradient(from 90deg at top, red, blue 50%)")
        == "conic-gradient(from 90deg at center top, red, blue 50%)")
  }

  @Test func repeatingGradientsKeepTheirPrefix() {
    #expect(
      serialized("REPEATING-Radial-Gradient(red, blue)") == "repeating-radial-gradient(red, blue)")
  }

  @Test func layersAreWrittenInTurn() {
    #expect(serialized("none, linear-gradient(red)") == "none, linear-gradient(red)")
    #expect(
      serialized("url(a.png), linear-gradient(red)") == "url(\"a.png\"), linear-gradient(red)")
  }

  @Test func crossFadeWritesEachImageBeforeItsPercentage() {
    #expect(serialized("cross-fade( 1% red, green)") == "cross-fade(red 1%, green)")
    #expect(
      serialized("cross-fade(50% url(a.png), 50% linear-gradient(to top left, red, blue))")
        == "cross-fade(url(\"a.png\") 50%, linear-gradient(to left top, red, blue) 50%)")
  }

  @Test func aLayerThisCannotWriteLeavesTheValueAsWritten() {
    #expect(serialized("image-set(url(a.png) 1x), linear-gradient(red)") == nil)
  }
}
