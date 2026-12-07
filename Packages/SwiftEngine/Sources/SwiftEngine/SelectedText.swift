import Layout
import StyleOutput

/// The plain text a selection copies: the selected text as laid out (white
/// space collapsed as it is shown), line by line, with a line break between
/// block containers and at preserved line breaks, and a space where a line
/// wrapped at white space.
extension PageText {
  func selectedText(_ ranges: [StyledNodeID: Range<Int>]) -> String {
    var result = ""
    var previous: (line: TextLayoutIndex.Line, last: TextFragment)?
    for line in index.lines {
      let pieces = line.texts.compactMap { text -> (TextFragment, String)? in
        guard let range = ranges[text.fragment.node],
          let piece = Self.selectedPart(of: text.fragment, range)
        else { return nil }
        return (text.fragment, piece)
      }
      guard let first = pieces.first, let last = pieces.last else { continue }
      if let previous {
        result += separator(
          from: previous.last, to: first.0, sameBlock: previous.line.block == line.block)
      }
      result += pieces.map(\.1).joined()
      previous = (line, last.0)
    }
    return result
  }

  /// What goes between the text of two lines that follow each other.
  private func separator(from before: TextFragment, to after: TextFragment, sameBlock: Bool)
    -> String
  {
    guard sameBlock else { return "\n" }
    let gaps: [(String, StyledNodeID)]
    if before.node == after.node {
      gaps = [
        (
          source(of: before.node, before.sourceRange.upperBound..<after.sourceRange.lowerBound),
          before.node
        )
      ]
    } else {
      let beforeText = text(of: before.node).utf16.count
      gaps = [
        (source(of: before.node, before.sourceRange.upperBound..<beforeText), before.node),
        (source(of: after.node, 0..<after.sourceRange.lowerBound), after.node),
      ]
    }
    let breaks = gaps.contains { gap, node in
      gap.contains("\n") && preservesBreaks(node)
    }
    if breaks { return "\n" }
    let spaces = gaps.contains { gap, _ in gap.contains { $0.isWhitespace } }
    return spaces ? " " : ""
  }

  /// The code units `range` of a text node's text that no fragment shows:
  /// white space that collapsed or hung at a line's end, or a preserved
  /// line feed.
  private func source(of node: StyledNodeID, _ range: Range<Int>) -> String {
    let units = Array(text(of: node).utf16)
    guard range.lowerBound <= range.upperBound, range.upperBound <= units.count else { return "" }
    return String(decoding: units[range], as: UTF16.self)
  }

  private func preservesBreaks(_ node: StyledNodeID) -> Bool {
    switch styledDocument.tree.style(of: node).whiteSpaceCollapse {
    case .breakSpaces, .preserve, .preserveBreaks: true
    case .collapse, .preserveSpaces: false
    }
  }

  /// The part of a fragment's text that stands for `range` of its node's
  /// text, or nil when none of it does.
  static func selectedPart(of fragment: TextFragment, _ range: Range<Int>) -> String? {
    let offsets = fragment.sourceOffsets
    let covered = offsets.indices.dropLast().filter { index in
      offsets[index] < range.upperBound && offsets[index + 1] > range.lowerBound
    }
    guard let first = covered.first, let last = covered.last else { return nil }
    let units = Array(fragment.text.utf16)
    return String(decoding: units[first...last], as: UTF16.self)
  }
}
