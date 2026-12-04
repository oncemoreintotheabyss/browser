/// The Unicode Bidirectional Algorithm for a whole text, which may hold
/// several bidi paragraphs: a paragraph separator (Bidi_Class B, such as a
/// line feed) ends one and starts the next, and each is resolved alone.
struct BidiText {
  /// One bidi paragraph and where it is in the text.
  private struct Part {
    var start: Int
    var paragraph: BidiParagraph
  }

  private let parts: [Part]

  /// The embedding level of each scalar, before lines are known.
  let levels: [UInt8]

  /// Resolves a text.
  ///
  /// - Parameters:
  ///   - scalars: The text.
  ///   - baseDirection: Every paragraph's direction, or nil for each to
  ///     take its own from its first strong character.
  init(scalars: [Unicode.Scalar], baseDirection: TextDirection?) {
    var parts: [Part] = []
    var levels: [UInt8] = []
    var start = 0
    while start < scalars.count {
      let separator = scalars[start...].firstIndex { $0.bidiClass == .paragraphSeparator }
      let end = separator.map { $0 + 1 } ?? scalars.count
      let paragraph = BidiParagraph(
        scalars: Array(scalars[start..<end]), baseDirection: baseDirection)
      parts.append(Part(start: start, paragraph: paragraph))
      levels += paragraph.levels
      start = end
    }
    self.parts = parts
    self.levels = levels
  }

  /// The levels of the scalars of one line, after rule L1 has sent the
  /// line's trailing white space to the paragraph level.
  func levels(ofLine range: Range<Int>) -> [UInt8] {
    var lineLevels: [UInt8] = []
    for part in parts {
      let partRange = part.start..<(part.start + part.paragraph.levels.count)
      let shared = range.clamped(to: partRange)
      guard !shared.isEmpty else { continue }

      let local = (shared.lowerBound - part.start)..<(shared.upperBound - part.start)
      lineLevels += BidiLineOrder.levels(ofLine: local, in: part.paragraph)
    }
    return lineLevels
  }
}
