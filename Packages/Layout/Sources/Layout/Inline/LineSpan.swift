import DisplayList

/// How far across a line one character or one atomic inline-level box goes:
/// what `text-overflow` hides whole or not at all.
struct LineSpan {
  var left: Double
  var right: Double

  /// The same span seen from the other side of the line.
  var mirrored: Self { Self(left: -right, right: -left) }

  /// The spans of the characters and atomic boxes in a fragment on a line,
  /// whose parent is at `offset` on the line.
  static func spans(of fragment: Fragment, offset: Double) -> [Self] {
    let left = offset + fragment.rectangle.origin.x
    switch fragment {
    case .text(let text): return characters(of: text, left: left)
    case .line: return []
    case .box(let box):
      switch box.kind {
      case .atomicInline: return [Self(left: left, right: left + fragment.rectangle.size.width)]
      // Out of flow.
      case .block: return []
      case .inline: return box.children.flatMap { spans(of: $0, offset: left) }
      }
    }
  }

  /// The characters of a text fragment: in this property's definition the
  /// term means "grapheme cluster".
  private static func characters(of text: TextFragment, left: Double) -> [Self] {
    var start = 0
    return text.text.map { character in
      let end = start + character.utf16.count
      defer { start = end }
      let edges = (text.caretPositions[start], text.caretPositions[end])
      return Self(left: left + min(edges.0, edges.1), right: left + max(edges.0, edges.1))
    }
  }

  /// Where the visible part of a line with `spans` ends when nothing visible
  /// may pass `limit`: after the last span before the first that does. The
  /// first is visible whatever its size: "The first character or atomic
  /// inline-level element on a line must be clipped rather than ellipsed."
  static func visibleEnd(of spans: [Self], limit: Double) -> Double {
    let hiddenFrom = spans.filter { $0.right > limit }.map(\.left).min() ?? .infinity
    let first = spans.min { $0.left < $1.left }?.right ?? 0
    return spans.filter { $0.left < hiddenFrom }.map(\.right).max() ?? first
  }
}
