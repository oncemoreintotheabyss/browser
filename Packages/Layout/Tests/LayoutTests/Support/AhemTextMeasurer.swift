import Layout
import StyleOutput

/// A text measurer that measures every font as if it were Ahem, the test
/// font web-platform-tests uses: every character, the space included, is a
/// square one em wide, the ascent is 0.8 em, the descent 0.2 em, there is no
/// line gap, and the x-height is 0.8 em. So a ported wpt test that uses Ahem
/// lays out here with the same numbers, and every expectation is exact.
///
/// The sanctioned fake conformer of a protocol (root `AGENT.md`), and the
/// measurer every fixture in this package was laid out with.
struct AhemTextMeasurer: TextMeasuring {
  func extents(of style: ComputedStyle) -> FontExtents {
    FontExtents(
      ascent: style.fontSize * 0.8,
      descent: style.fontSize * 0.2,
      lineGap: 0,
      xHeight: style.fontSize * 0.8
    )
  }

  func width(of text: String, in style: ComputedStyle) -> Double {
    Double(text.unicodeScalars.count) * style.fontSize
  }
}
