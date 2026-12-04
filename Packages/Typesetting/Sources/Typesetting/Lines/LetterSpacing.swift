/// CSS `letter-spacing`, CSS Text 3 §7.2: "Letter-spacing is applied to
/// each typographic character unit by inserting half of the additional
/// spacing on each side; except it is not applied at the beginning or end
/// of a line." So the room between two adjacent units is the average of
/// their spacings, and there is none before a line's first unit or after
/// its last. "Letter spacing is inserted after RTL reordering", so lines
/// place it in visual order.
///
/// A unit is a shaped cluster (a ligature is one, but a non-zero spacing
/// turns optional ligatures off) or an atomic inline; "each consecutive run
/// of atomic inlines ... is treated as a single typographic character
/// unit", so two adjacent ones have nothing between them. "Letter spacing
/// ignores invisible zero-width formatting characters": a cluster of
/// default-ignorable characters is no unit.
enum LetterSpacing {
  struct Unit {
    /// The UTF-16 offset of the unit's first code unit.
    var offset: Int

    /// The unit's `letter-spacing`.
    var spacing: Double

    var isAtomicInline: Bool
  }

  /// The room between two units next to each other.
  static func gap(between first: Unit, and second: Unit) -> Double {
    first.isAtomicInline && second.isAtomicInline ? 0 : (first.spacing + second.spacing) / 2
  }

  /// The units of an item in text order.
  static func units(of item: TextItem, session: ShapingSession) -> [Unit] {
    let text = session.text
    let spacing = text.spans[item.spanIndex].letterSpacing
    if text.isTab(item.range.lowerBound) {
      return []
    }
    if text.atomicInlines[item.spanIndex] != nil {
      return [
        Unit(offset: text.offsets[item.range.lowerBound], spacing: spacing, isAtomicInline: true)
      ]
    }
    let clusters = Set(session.runs(of: item).flatMap(\.glyphs).map(\.cluster))
    return clusters.sorted().filter { isVisible($0, in: text) }.map {
      Unit(offset: $0, spacing: spacing, isAtomicInline: false)
    }
  }

  /// A run with room put between its units, and the room that goes before
  /// its first unit, after the unit before it on the line.
  ///
  /// - Parameters:
  ///   - run: The run, in drawing order.
  ///   - spacing: Its span's `letter-spacing`.
  ///   - previous: The unit before the run on the line, if any; on return,
  ///     the run's last unit, if it has one.
  static func spaced(
    _ run: ShapedRun, spacing: Double, after previous: inout Unit?, text: ParagraphText
  ) -> (run: ShapedRun, leadingGap: Double) {
    var spaced = run
    var leadingGap = 0.0
    var shift = 0.0
    var cluster: Int?
    for index in spaced.glyphs.indices {
      let glyph = spaced.glyphs[index]
      if glyph.cluster != cluster, isVisible(glyph.cluster, in: text) {
        let unit = Unit(offset: glyph.cluster, spacing: spacing, isAtomicInline: false)
        let gap = previous.map { Self.gap(between: $0, and: unit) } ?? 0
        if cluster == nil {
          leadingGap = gap
        } else {
          shift += gap
        }
        cluster = glyph.cluster
        previous = unit
      }
      spaced.glyphs[index].position.x += shift
    }
    spaced.advance += shift
    return (spaced, leadingGap)
  }

  private static func isVisible(_ offset: Int, in text: ParagraphText) -> Bool {
    text.scalar(atCodeUnit: offset).map { !$0.properties.isDefaultIgnorableCodePoint } ?? true
  }
}
