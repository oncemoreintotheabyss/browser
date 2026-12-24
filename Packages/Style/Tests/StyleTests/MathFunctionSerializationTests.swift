import CSSParser
import Style
import Testing

/// `MathFunctionSerialization`: a math function as a specified value, simplified (CSS Values 4,
/// section 10.10.1) and serialized (section 10.13). The cases come from web-platform-tests'
/// `css/css-values` serialize files.
struct MathFunctionSerializationTests {
  @Test(arguments: [
    ("calc(1 * NaN)", "calc(NaN)"),
    ("calc(1 * infinity / infinity)", "calc(NaN)"),
    ("calc(1 * -infinity * -infinity)", "calc(infinity)"),
    ("calc(1 * 1/infinity)", "calc(0)"),
    ("calc(1 * min(inFInity*4, 0))", "calc(0)"),
    ("calc(1 * clamp(-inFinity, infinity, 10))", "calc(10)"),
    ("calc(infinity * 1px)", "calc(infinity * 1px)"),
    ("calc(-infinity * 1deg)", "calc(-infinity * 1deg)"),
    ("calc(NaN * 1%)", "calc(NaN * 1%)"),
  ])
  func infinitiesAndNaNAreKeywords(_ value: String, _ expected: String) {
    #expect(serialization(value) == expected)
  }

  @Test(arguments: [
    ("clamp(1px, 2px, 3px)", "calc(2px)"),
    ("calc(clamp(1px, 2px, clamp(2px, 3px, 4px)))", "calc(2px)"),
    ("clamp(10px, 35px /*foo*/, 30px)", "calc(30px)"),
    ("calc(1in)", "calc(96px)"),
    ("calc(2 * 1px + 3px)", "calc(5px)"),
    ("min(1turn, 10deg)", "calc(10deg)"),
    ("calc(10% + 20%)", "calc(30%)"),
    ("calc(110px / 10px * 1px)", "calc(11px)"),
    ("calc(1s + 500ms)", "calc(1.5s)"),
  ])
  func valuesThatCanBeComputedAreComputed(_ value: String, _ expected: String) {
    #expect(serialization(value) == expected)
  }

  @Test(arguments: [
    ("calc(1vh + 2px + 3%)", "calc(3% + 2px + 1vh)"),
    ("calc(5px + 6em + 1vh)", "calc(6em + 5px + 1vh)"),
    ("calc(-8px + 9em + 1vh)", "calc(9em - 8px + 1vh)"),
    ("calc(1px + 2em + 3px)", "calc(2em + 4px)"),
    ("calc(2 * (1em + 1px))", "calc(2em + 2px)"),
    ("calc(3 * 2em)", "calc(6em)"),
    ("calc(calc(300px - 1 * (0% + 100px)))", "calc(0% + 200px)"),
    ("calc(calc(300px - -1 * (0% + 100px)))", "calc(0% + 400px)"),
    ("calc(10px - (1em - 2px))", "calc(-1em + 12px)"),
  ])
  func sumsCombineTheirUnitsAndSortThem(_ value: String, _ expected: String) {
    #expect(serialization(value) == expected)
  }

  @Test(arguments: [
    ("min(1em, 10px)", "min(1em, 10px)"),
    ("calc(min(1em, 10px))", "min(1em, 10px)"),
    ("max(1em, 1px, 2px)", "max(1em, 2px)"),
    ("clamp(1em, 2px, 3px)", "clamp(1em, 2px, 3px)"),
    ("clamp(none, 1em, 3px)", "min(1em, 3px)"),
    ("clamp(1em, 2px, none)", "max(1em, 2px)"),
    ("clamp(none, 1em, none)", "calc(1em)"),
    ("clamp(1px, 2px, clamp(none, 4px, 5em))", "clamp(1px, 2px, min(4px, 5em))"),
    ("calc(min(1em, 10px) / 2)", "calc(0.5 * min(1em, 10px))"),
    ("calc(10px - min(1em, 10px))", "calc(10px - min(1em, 10px))"),
  ])
  func functionsThatCannotBeComputedStay(_ value: String, _ expected: String) {
    #expect(serialization(value) == expected)
  }

  @Test(arguments: [
    ("progress(100px, 0px, 100px)", "calc(1)"),
    ("progress(150px, 0px, 100px)", "calc(1)"),
    ("progress(no-clamp 150px, 0px, 100px)", "calc(1.5)"),
    ("progress(2rad, 1rad, 1rad)", "calc(0)"),
    ("progress(1%, (10% - 10%), 100%)", "calc(0.01)"),
    ("progress(no-clamp 2s, 1s, 1s)", "calc(infinity)"),
    ("calc(0.5 * progress(100px, 0px, 100px))", "calc(0.5)"),
    ("progress(10em, 0px, 10em)", "progress(10em, 0px, 10em)"),
    ("progress(no-clamp 10em, 0px, 10rem)", "progress(no-clamp 10em, 0px, 10rem)"),
  ])
  func progressIsANumber(_ value: String, _ expected: String) {
    #expect(serialization(value) == expected)
  }

  @Test func progressNeedsThreeArgumentsOfOneType() {
    #expect(serialization("progress(1px, 0px)") == nil)
    #expect(serialization("progress(1px, 0deg, 1px)") == nil)
    #expect(serialization("progress(clamp 1px, 0px, 1px)") == nil)
    #expect(serialization("progress(1px * 1px, 1px * 1px, 1px * 1px)") == nil)
  }

  @Test func aValueThatIsNotAMathFunctionHasNoSerialization() {
    #expect(serialization("10px") == nil)
    #expect(serialization("calc(1px + )") == nil)
  }

  private func serialization(_ text: String) -> String? {
    var parser = CSSSyntaxParser(text)
    return parser.parseComponentValue().flatMap { MathFunctionSerialization.specifiedValue(of: $0) }
  }
}
