import StyleOutput
import Testing

@testable import MathML

/// Scripts in STIX Two Math, at a size that makes a design unit one pixel.
@Suite struct ScriptLayoutTests {
  private let constants = MathConstants(font: Fonts.math)
  private let base = MathBox(inlineSize: 500, lineAscent: 450, lineDescent: 0)
  private let script = MathBox(inlineSize: 350, lineAscent: 490, lineDescent: 0)

  private func layout(
    _ base: MathBox, sub lower: MathBox? = nil, sup upper: MathBox? = nil,
    shift: MathShift = .normal
  ) -> ScriptLayout {
    ScriptLayout(
      base: base, subscript: lower, superscript: upper, shift: shift, constants: constants)
  }

  @Test func compactMathShiftLowersASuperscript() {
    #expect(layout(base, sup: script).superscript?.baselineRise == 360)
    #expect(layout(base, sup: script, shift: .compact).superscript?.baselineRise == 252)
  }

  @Test func aTallBaseRaisesASuperscriptWhateverTheShift() {
    let tall = MathBox(inlineSize: 500, lineAscent: 1000, lineDescent: 0)

    // Its ink, 1000, less the font's largest drop from the base's top, 230.
    #expect(layout(tall, sup: script, shift: .compact).superscript?.baselineRise == 770)
  }

  @Test func mathShiftDoesNotMoveASubscript() {
    let normal = layout(base, sub: script)

    #expect(normal.subscript == MathPlacement(inlineOffset: 500, baselineRise: -210))
    #expect(layout(base, sub: script, shift: .compact) == normal)
  }

  @Test func aScriptIsFollowedByASpace() {
    #expect(layout(base, sup: script).content.inlineSize == 500 + 350 + 40)
  }

  @Test func theBoxReachesAroundBothScripts() {
    let content = layout(base, sub: script, sup: script).content

    // The font's shifts, 360 and 210, leave a gap of 80, 70 less than its least: the superscript
    // goes up 20, to its highest, and the subscript down 50.
    #expect(content.lineAscent == 870)
    #expect(content.lineDescent == 260)
  }

  @Test func theTwoScriptsAreKeptApart() throws {
    let deep = MathBox(inlineSize: 350, lineAscent: 490, lineDescent: 200)

    let both = layout(base, sub: script, sup: deep)

    let superscriptBottom = try #require(both.superscript?.baselineRise) - 200
    let subscriptTop = try #require(both.subscript?.baselineRise) + 490
    // The gap is the font's 150, and the superscript's bottom goes no higher than its 380.
    #expect(superscriptBottom - subscriptTop == 150)
    #expect(superscriptBottom == 380)
  }

  @Test func aSuperscriptClearsASlantedBase() {
    var slanted = base
    slanted.italicCorrection = 60

    let both = layout(slanted, sub: script, sup: script)

    #expect(both.superscript?.inlineOffset == 560)
    #expect(both.subscript?.inlineOffset == 500)
  }

  @Test func aLargeOperatorsSubscriptGoesUnderItsSlant() {
    var integral = base
    integral.italicCorrection = 60
    integral.isLargeOperator = true

    let both = layout(integral, sub: script, sup: script)

    #expect(both.superscript?.inlineOffset == 500)
    #expect(both.subscript?.inlineOffset == 440)
  }
}
