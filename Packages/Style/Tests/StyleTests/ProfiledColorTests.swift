import Style
import StyleOutput
import Testing

/// `device-cmyk()` and `color()` in a custom color space (CSS Color 5,
/// sections 5 and 6), where they differ from the sample values.
struct ProfiledColorTests {
  @Test(arguments: [
    "device-cmyk(0, 81%, 81%, 30%)",
    "device-cmyk(0 81% 81%)",
    "device-cmyk(0 81% 81% 30% 0)",
    "device-cmyk(0, 0.81, 0.81, 0.3, 1)",
    "device-cmyk(0 81% 81% 30deg)",
  ])
  func deviceCMYKOutsideItsGrammarIsInvalid(text: String) {
    #expect(ColorSampleTests.color(text) == nil)
  }

  @Test func deviceCMYKTakesMathFunctions() throws {
    let color = try #require(ColorSampleTests.color("device-cmyk(0 0 0 calc(50% + 50%))"))
    #expect(color == AbsoluteColor(red: 0, green: 0, blue: 0, alpha: 1))
  }

  /// No `@color-profile` can be loaded, so every custom color space is a
  /// non-existent one and the color is invalid: the declaration is dropped
  /// and an earlier one stays.
  @Test func customColorSpaceIsDropped() {
    #expect(ColorSampleTests.color("color(--swop 0 0.7 0.2 0)") == nil)
  }
}
