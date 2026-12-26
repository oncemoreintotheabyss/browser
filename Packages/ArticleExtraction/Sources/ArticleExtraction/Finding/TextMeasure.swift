/// How much text an element holds, and of what kind, in characters. A character of Chinese,
/// Japanese, or Korean counts as two, since it says as much as two or more letters do.
struct TextMeasure {
  /// The characters in links to elsewhere.
  var linked = 0
  /// The characters of the longest run of text.
  var longestRun = 0
  /// The characters of running text: runs long enough to be a sentence, and mostly not links.
  var running = 0
  /// All the characters.
  var total = 0

  static func += (left: inout TextMeasure, right: TextMeasure) {
    left.linked += right.linked
    left.longestRun = max(left.longestRun, right.longestRun)
    left.running += right.running
    left.total += right.total
  }

  /// Adds a run of text, which ends where a paragraph or another block does.
  mutating func add(_ run: TextRun) {
    total += run.length
    linked += run.linked
    guard run.length >= Self.sentenceLength, run.linked * 2 < run.length else { return }
    running += run.length - run.linked
    longestRun = max(longestRun, run.length)
  }

  /// The length from which a run of text is taken for a sentence: menus, buttons, dates, and
  /// headings are mostly shorter. `decisions/how-the-article-is-found.md` says where it is from.
  static let sentenceLength = 40
}
