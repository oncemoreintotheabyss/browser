/// A paragraph's text laid out for the algorithms that work on it: as
/// UTF-16 code units, which is what offsets are reported in, and as
/// Unicode scalars, which is what the Unicode algorithms are defined on.
///
/// Inside the package, positions in text are scalar indices. They are
/// turned into UTF-16 offsets at the edges, with ``offsets``.
struct ParagraphText {
  /// The spans' texts joined, as UTF-16.
  let codeUnits: [UInt16]

  /// The spans' texts joined, as scalars.
  let scalars: [Unicode.Scalar]

  /// The UTF-16 offset of each scalar, and one more entry: the length of
  /// the text.
  let offsets: [Int]

  /// For each scalar, the index of the span it is from.
  let spanIndices: [Int]

  /// Entry `i` is the number of tabs before scalar `i`.
  private let tabsBefore: [Int]

  /// The spans, for their per-span properties.
  let spans: [TextSpan]

  /// For each span, the atomic inline it holds instead of text, if any.
  let atomicInlines: [AtomicInline?]

  /// For each span, the index of its first scalar, and one more entry: the
  /// number of scalars. A span of empty text starts where the next does.
  let spanStarts: [Int]

  /// For each scalar, whether a user-perceived character (an extended
  /// grapheme cluster) starts there, and one more entry, true, for the end
  /// of the text.
  let startsCharacter: [Bool]

  init(spans: [TextSpan]) {
    var codeUnits: [UInt16] = []
    var scalars: [Unicode.Scalar] = []
    var offsets: [Int] = []
    var spanIndices: [Int] = []
    var spanStarts: [Int] = []
    for (spanIndex, span) in spans.enumerated() {
      spanStarts.append(scalars.count)
      for scalar in span.paragraphText.unicodeScalars {
        offsets.append(codeUnits.count)
        scalars.append(scalar)
        spanIndices.append(spanIndex)
        codeUnits.append(contentsOf: scalar.utf16)
      }
    }
    offsets.append(codeUnits.count)
    spanStarts.append(scalars.count)

    // A character may straddle two spans (a combining mark that starts a
    // span), so characters are counted in the joined text.
    var startsCharacter = [Bool](repeating: false, count: scalars.count + 1)
    var index = 0
    for character in spans.map(\.paragraphText).joined() {
      startsCharacter[index] = true
      index += character.unicodeScalars.count
    }
    startsCharacter[scalars.count] = true

    self.codeUnits = codeUnits
    self.scalars = scalars
    self.offsets = offsets
    self.spanIndices = spanIndices
    self.startsCharacter = startsCharacter
    self.spanStarts = spanStarts
    self.spans = spans
    atomicInlines = spans.map(\.atomicInline)
    var tabsBefore = [0]
    for scalar in scalars {
      tabsBefore.append(tabsBefore[tabsBefore.count - 1] + (scalar == "\t" ? 1 : 0))
    }
    self.tabsBefore = tabsBefore
  }

  /// Whether the scalar at `index` is a tab.
  func isTab(_ index: Int) -> Bool {
    scalars[index] == "\t"
  }

  /// Whether a range of scalars holds a tab.
  func containsTab(_ range: Range<Int>) -> Bool {
    tabsBefore[range.upperBound] > tabsBefore[range.lowerBound]
  }

  /// The scalar that starts at a UTF-16 offset, or nil when the offset is
  /// inside one.
  func scalar(atCodeUnit offset: Int) -> Unicode.Scalar? {
    var low = 0
    var high = scalars.count
    while low < high {
      let middle = (low + high) / 2
      if offsets[middle] < offset { low = middle + 1 } else { high = middle }
    }
    return low < scalars.count && offsets[low] == offset ? scalars[low] : nil
  }

  /// The atomic inline the scalar at `index` stands for, if it is one.
  func atomicInline(at index: Int) -> AtomicInline? {
    atomicInlines[spanIndices[index]]
  }

  /// The text of a range of scalars.
  func string(in range: Range<Int>) -> String {
    String(
      decoding: codeUnits[offsets[range.lowerBound]..<offsets[range.upperBound]], as: UTF16.self)
  }

  /// The UTF-16 range of a range of scalars.
  func codeUnitRange(of range: Range<Int>) -> Range<Int> {
    offsets[range.lowerBound]..<offsets[range.upperBound]
  }
}
