import StyleOutput
import Testing
import Typesetting

@testable import Layout

/// How Layout asks Typesetting about text.
@Suite struct StyledTextMeasurerTests {
  private let measurer = StyledTextMeasurer(measurer: FixedWidthTextMeasurer())

  private var style: ComputedStyle {
    var style = ComputedStyle()
    style.fontFamily = [.named("Helvetica Neue"), .generic(.sansSerif)]
    style.fontSize = 20
    style.fontStretch = 75
    style.fontStyle = .oblique(degrees: 10)
    style.fontWeight = 700
    return style
  }

  @Test func asksForTheComputedFont() {
    let request = StyledTextMeasurer.fontRequest(for: style)

    #expect(
      request
        == FontRequest(
          families: [.named("Helvetica Neue"), .generic(.sansSerif)],
          weight: 700,
          style: .oblique,
          stretch: 75,
          size: 20
        )
    )
  }

  @Test func measuresSpacesAtEitherEnd() {
    #expect(measurer.width(of: " ab c ", in: style) == 120)
  }

  @Test func measuresNothingAsZero() {
    #expect(measurer.width(of: "", in: style) == 0)
  }

  @Test func readsTheFontsExtents() {
    let extents = measurer.extents(of: style)

    #expect(extents == FontExtents(ascent: 16, descent: 4, lineGap: 0, xHeight: 16))
  }
}
