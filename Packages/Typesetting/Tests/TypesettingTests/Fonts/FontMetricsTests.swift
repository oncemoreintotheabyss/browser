import DisplayList
import Testing
import Typesetting

/// Metrics differ between OS versions, so these check how they relate, not
/// what they are.
@Suite struct FontMetricsTests {
  static let names = [
    "Helvetica", "Helvetica-Bold", "TimesNewRomanPSMT", "Courier", "Menlo-Regular",
  ]

  static func metrics(_ postScriptName: String, size: Double) -> FontMetrics? {
    FontResolver().metrics(of: Font(source: .installed(postScriptName: postScriptName), size: size))
  }

  @Test(arguments: names)
  func heightsAreOrdered(name: String) throws {
    let metrics = try #require(Self.metrics(name, size: 20))

    #expect(metrics.xHeight > 0)
    #expect(metrics.capHeight > metrics.xHeight)
    #expect(metrics.ascent >= metrics.capHeight)
    #expect(metrics.descent > 0)
    #expect(metrics.lineGap >= 0)
    #expect(metrics.ascent + metrics.descent > 16)
    #expect(metrics.ascent + metrics.descent < 30)
  }

  @Test(arguments: names)
  func underlineSitsJustBelowTheBaseline(name: String) throws {
    let metrics = try #require(Self.metrics(name, size: 20))

    #expect(metrics.underlinePosition > 0)
    #expect(metrics.underlinePosition < metrics.descent + metrics.underlineThickness)
    #expect(metrics.underlineThickness > 0)
    #expect(metrics.underlineThickness < 4)
  }

  @Test(arguments: names)
  func normalLineHeightIsAscentDescentAndLineGap(name: String) throws {
    let metrics = try #require(Self.metrics(name, size: 20))

    #expect(metrics.normalLineHeight == metrics.ascent + metrics.descent + metrics.lineGap)
    #expect(metrics.normalLineHeight >= 20)
  }

  @Test(arguments: names)
  func metricsScaleWithSize(name: String) throws {
    let small = try #require(Self.metrics(name, size: 10))
    let large = try #require(Self.metrics(name, size: 40))

    #expect(abs(large.ascent - small.ascent * 4) < 0.001)
    #expect(abs(large.descent - small.descent * 4) < 0.001)
    #expect(abs(large.xHeight - small.xHeight * 4) < 0.001)
    #expect(abs(large.underlineThickness - small.underlineThickness * 4) < 0.001)
    #expect(large.unitsPerEm == small.unitsPerEm)
  }

  @Test func unitsPerEmIsTheFontsOwnGrid() throws {
    let metrics = try #require(Self.metrics("Helvetica", size: 20))

    #expect(metrics.unitsPerEm == 1000 || metrics.unitsPerEm == 2048)
  }

  @Test func aFontThatCannotBeFoundHasNoMetrics() {
    #expect(Self.metrics("NoSuchFont-Regular", size: 20) == nil)
    #expect(Self.metrics(".SFNS-Regular", size: 20) == nil)
    #expect(
      FontResolver().metrics(
        of: Font(source: .loaded(identifier: FontIdentifier(rawValue: 1)), size: 20)) == nil)
  }

  @Test func theFixedWidthArithmeticOfPlainData() {
    let metrics = FontMetrics(
      ascent: 8, descent: 2, lineGap: 1, xHeight: 5, capHeight: 7, underlinePosition: 1,
      underlineThickness: 0.5,
      unitsPerEm: 1000)

    #expect(metrics.normalLineHeight == 11)
  }
}
