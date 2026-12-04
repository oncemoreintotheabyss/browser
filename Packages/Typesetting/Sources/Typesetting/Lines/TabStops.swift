/// Where a preserved tab ends, CSS Text 3 §4.2: "each preserved tab is
/// rendered as a horizontal shift that lines up the start edge of the next
/// glyph with the next tab stop. If this distance is less than 0.5ch, then
/// the subsequent tab stop is used instead. Tab stops occur at points that
/// are multiples of the tab size from the starting content edge of the
/// preserved tab's nearest block container ancestor." and "If the tab size
/// is zero, preserved tabs are not rendered."
///
/// Stops are measured from the line's left edge, which is the block's
/// content edge unless Layout moves the line (`text-indent`, floats), and
/// the font is the tab's own, not the block container's.
struct TabStops {
  /// The distance between stops.
  let interval: Double

  /// The advance of "0" in the tab's font: 1ch.
  let zeroAdvance: Double

  /// Where a tab that starts at `position` ends.
  func end(ofTabAt position: Double) -> Double {
    guard interval > 0 else { return position }

    var stop = ((position / interval).rounded(.down) + 1) * interval
    if stop - position < zeroAdvance / 2 {
      stop += interval
    }
    return stop
  }
}
