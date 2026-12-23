import CSSParser
import Style
import StyleOutput
import Testing

/// `transform` serialized: the specified value by `TransformListSerialization`, as
/// `element.style` gives it, and the computed value by `ComputedValueSerialization`, as
/// `getComputedStyle()` resolves it, one matrix.
struct TransformSerializationTests {
  @Test(arguments: [
    ("none", "none"),
    ("rotate(45deg)", "rotate(45deg)"),
    ("ROTATE(calc(45deg + 45deg))", "rotate(calc(90deg))"),
    ("rotate(min(.25turn))", "rotate(calc(90deg))"),
    ("scale(calc(.1 + min(.1)))", "scale(calc(0.2))"),
    ("scale(.5,2)", "scale(0.5, 2)"),
    ("translateX(10PX) skewy(0)", "translateX(10px) skewY(0)"),
    ("rotate(calc(1deg * NaN))", "rotate(calc(NaN * 1deg))"),
  ])
  func specifiedValues(_ value: String, _ expected: String) {
    #expect(specified(value) == expected)
  }

  @Test(arguments: ["rotate(45)", "translate(1px 2px)", "rotateX(45deg)", "none none", "10px"])
  func invalidValuesHaveNoSerialization(_ value: String) {
    #expect(specified(value) == nil)
  }

  @Test func noneComputesToNone() {
    #expect(computed([]) == "none")
  }

  @Test func functionsMultiplyIntoOneMatrix() {
    #expect(computed([.scale(horizontal: 0.2, vertical: 0.2)]) == "matrix(0.2, 0, 0, 0.2, 0, 0)")
    #expect(computed([.rotate(degrees: 90)]) == "matrix(0, 1, -1, 0, 0, 0)")
    #expect(
      computed([
        .translate(horizontal: .length(pixels: 10), vertical: .length(pixels: 0)),
        .scale(horizontal: 2, vertical: 3),
      ]) == "matrix(2, 0, 0, 3, 10, 0)")
    #expect(
      computed([
        .scale(horizontal: 2, vertical: 3),
        .translate(horizontal: .length(pixels: 10), vertical: .length(pixels: 0)),
      ]) == "matrix(2, 0, 0, 3, 20, 0)")
  }

  private func specified(_ text: String) -> String? {
    var parser = CSSSyntaxParser(text)
    return TransformListSerialization.specifiedValue(of: parser.parseComponentValueList())
  }

  private func computed(_ functions: [TransformFunction]) -> String {
    var style = ComputedStyle()
    style.transform = functions
    return ComputedValueSerialization.value(of: .transform, in: style)
  }
}
