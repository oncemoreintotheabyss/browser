import StyleOutput
import Testing

@testable import MathML

/// Fractions in STIX Two Math, at a size that makes a design unit one pixel.
@Suite struct FractionLayoutTests {
  private let constants = MathConstants(font: Fonts.math)

  private func fraction(
    _ style: MathStyle, _ numerator: MathBox = .digit, over denominator: MathBox = .digit,
    thickness: Double = 68
  ) -> FractionLayout {
    FractionLayout(
      numerator: numerator, denominator: denominator, lineThickness: thickness, style: style,
      constants: constants)
  }

  @Test func aCompactFractionIsShorterThanADisplayedOne() {
    let compact = fraction(.compact)
    let normal = fraction(.normal)

    // The font's shifts.
    #expect(compact.numerator.baselineRise == 585)
    #expect(compact.denominator.baselineRise == -585)
    #expect(compact.content.lineAscent == 1285)
    #expect(normal.numerator.baselineRise == 640)
    #expect(normal.denominator.baselineRise == -640)
    #expect(normal.content.lineAscent == 1340)
  }

  @Test func aTallDenominatorIsKeptOffTheBar() {
    let tall = MathBox(inlineSize: 500, lineAscent: 1000, lineDescent: 100)

    // Half the bar, 34, the gap, 68 or 150, and the ink, 1000, below the axis, 258.
    #expect(fraction(.compact, over: tall).denominator.baselineRise == -844)
    #expect(fraction(.normal, over: tall).denominator.baselineRise == -926)
  }

  @Test func aNumeratorThatReachesBelowItsBaselineIsKeptOffTheBar() {
    let deep = MathBox(inlineSize: 500, lineAscent: 700, lineDescent: 300)

    // The ink, 300, the gap, 68 or 150, and half the bar, 34, above the axis, 258.
    #expect(fraction(.compact, deep).numerator.baselineRise == 660)
    #expect(fraction(.normal, deep).numerator.baselineRise == 742)
  }

  @Test func theNarrowerPartIsCentered() {
    let wide = MathBox(inlineSize: 900, lineAscent: 700, lineDescent: 0)

    let layout = fraction(.compact, over: wide)

    #expect(layout.content.inlineSize == 900)
    #expect(layout.numerator.inlineOffset == 200)
    #expect(layout.denominator.inlineOffset == 0)
  }

  @Test func theFractionReachesAroundItsBar() {
    let empty = MathBox(inlineSize: 0, lineAscent: 0, lineDescent: 0)

    let layout = fraction(.compact, empty, over: empty, thickness: 2000)

    // The numerator and denominator are a gap of 68 off the bar.
    #expect(layout.barRise == 258)
    #expect(layout.content.lineAscent == 1326)
    #expect(layout.content.lineDescent == 810)
  }

  @Test func withNoBarTheTwoAreAStack() {
    let compact = fraction(.compact, thickness: 0)
    let normal = fraction(.normal, thickness: 0)

    #expect(compact.numerator.baselineRise == 470)
    #expect(compact.denominator.baselineRise == -385)
    #expect(normal.numerator.baselineRise == 780)
    #expect(normal.denominator.baselineRise == -690)
  }

  @Test func aStackTooCloseTogetherIsSpreadEvenly() {
    let deep = MathBox(inlineSize: 500, lineAscent: 700, lineDescent: 45)

    let layout = fraction(.compact, deep, thickness: 0)

    // The font's shifts leave a gap of 110, 40 less than its least.
    #expect(layout.numerator.baselineRise == 490)
    #expect(layout.denominator.baselineRise == -405)
  }
}
