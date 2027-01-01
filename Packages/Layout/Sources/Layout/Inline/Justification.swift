import Typesetting

/// Widens the spaces of a line so that its content fills the line box.
///
/// [CSS Text 3, section 6.4](https://drafts.csswg.org/css-text-3/#justification)
/// leaves the method to the user agent. Ours has one kind of justification
/// opportunity, the word separator, so a line of Chinese or Japanese text
/// without spaces is not justified.
struct Justification {
  /// The paragraph's text, in UTF-16 code units.
  let text: [UInt16]

  /// `line` widened to `width`, and how much wider each space is: nil when
  /// it has no space to widen or is too wide already.
  func justified(_ line: TextLine, to width: Double) -> (line: TextLine, perSpace: Double)? {
    let spaces = rightEdgesOfSpaces(on: line)
    let free = width - line.width
    guard !spaces.isEmpty, free > 0 else { return nil }
    let perSpace = free / Double(spaces.count)
    /// Where what starts or ends at `position` goes.
    func moved(_ position: Double) -> Double {
      position + perSpace * Double(spaces.count { $0 <= position + Self.tolerance })
    }
    var result = line
    for index in line.runs.indices {
      let run = line.runs[index]
      let origin = moved(run.offset)
      result.runs[index].offset = origin
      result.runs[index].run = widened(run, perSpace: perSpace) { moved(run.offset + $0) - origin }
    }
    for index in line.atomicInlines.indices {
      result.atomicInlines[index].offset = moved(line.atomicInlines[index].offset)
    }
    for index in line.inlineBoxFragments.indices {
      let fragment = line.inlineBoxFragments[index]
      let left = moved(fragment.offset)
      result.inlineBoxFragments[index].offset = left
      result.inlineBoxFragments[index].width = moved(fragment.offset + fragment.width) - left
    }
    result.width = width
    return (result, perSpace)
  }

  private static let tolerance = 1e-6

  private func widened(_ run: LineRun, perSpace: Double, moved: (Double) -> Double) -> ShapedRun {
    var shaped = run.run
    for index in shaped.glyphs.indices {
      shaped.glyphs[index].position.x = moved(run.run.glyphs[index].position.x)
      if isSpace(shaped.glyphs[index].cluster) { shaped.glyphs[index].advance += perSpace }
    }
    shaped.advance += perSpace * Double(run.run.glyphs.count { isSpace($0.cluster) })
    return shaped
  }

  /// The right edge of each space that can be widened: those after the last
  /// tab, whose stop would move.
  private func rightEdgesOfSpaces(on line: TextLine) -> [Double] {
    let start = text[line.range].lastIndex(of: 0x09) ?? line.range.lowerBound
    return line.runs.flatMap { run in
      run.run.glyphs.filter { isSpace($0.cluster) && $0.cluster >= start }
        .map { run.offset + $0.position.x + $0.advance }
    }
  }

  /// U+0020 SPACE and U+00A0 NO-BREAK SPACE.
  private func isSpace(_ offset: Int) -> Bool {
    text[offset] == 0x20 || text[offset] == 0xA0
  }
}
