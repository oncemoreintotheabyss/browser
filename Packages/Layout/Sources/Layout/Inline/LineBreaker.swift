/// The items of one line, before they are placed.
struct InlineLine: Sendable {
  var items: [InlineItem] = []

  /// Whether the line ends with a preserved line feed.
  var endsWithForcedBreak = false
}

/// Distributes inline items among lines of a given width, greedily: each
/// line takes as much as fits, breaking at the last soft wrap opportunity
/// before it would overflow.
///
/// [CSS Text 3, section 5](https://drafts.csswg.org/css-text-3/#line-breaking):
/// "When wrapping is enabled (see white-space), the UA must minimize the
/// amount of content overflowing a line by wrapping the line at a soft wrap
/// opportunity, if one exists." Content between two opportunities that is
/// wider than the line overflows it: `overflow-wrap` and `word-break` are
/// not applied yet.
///
/// Where an opportunity falls at the edge of an inline box, section 5.5
/// says "the break occurs immediately before/after the box (at its margin
/// edge) rather than breaking the box between its content edge and the
/// content". So the start of an inline box goes with what follows it and the
/// end with what precedes it. "There is a soft wrap opportunity before and
/// after each replaced element or other atomic inline" (section 5.1).
///
/// Spaces that are removed or hang at the end of a line are not counted when
/// deciding whether content fits (section 4.1.2: "characters that
/// conditionally hang are not considered when measuring the line's contents
/// for fit").
struct LineBreaker {
  let widths: InlineWidths

  /// The width of the line boxes.
  let available: Double

  private var lines: [InlineLine] = []
  private var line = InlineLine()
  private var lineWidth = 0.0
  private var group: [InlineItem] = []

  /// Whether the group ends at a soft wrap opportunity, so that the next
  /// item that is not the end of an inline box starts a new group.
  private var groupEndsAtOpportunity = false

  init(widths: InlineWidths, available: Double) {
    self.widths = widths
    self.available = available
  }

  /// The lines `items` fall into.
  mutating func lines(of items: [InlineItem]) -> [InlineLine] {
    for item in items {
      take(item)
    }
    commitGroup()
    if !line.items.isEmpty {
      lines.append(line)
    }
    return lines
  }

  private mutating func take(_ item: InlineItem) {
    if groupEndsAtOpportunity, !item.isEnd {
      commitGroup()
    }
    switch item {
    case .atomic:
      if !group.allSatisfy(\.isStart) {
        commitGroup()
      }
      group.append(item)
      groupEndsAtOpportunity = true
    case .forcedBreak:
      group.append(item)
      commitGroup()
      line.endsWithForcedBreak = true
      lines.append(line)
      line = InlineLine()
      lineWidth = 0
    case .text(let segment):
      group.append(item)
      groupEndsAtOpportunity = segment.breaksAfter
    case .tab(let tab):
      group.append(item)
      groupEndsAtOpportunity = tab.breaksAfter
    case .end, .start:
      group.append(item)
    }
  }

  /// Puts the group on the current line if it fits, or on a new line if it
  /// does not. A group alone on a line stays there, overflowing if need be.
  private mutating func commitGroup() {
    defer {
      group = []
      groupEndsAtOpportunity = false
    }
    guard !group.isEmpty else { return }
    let (width, trailing) = measure(group, at: lineWidth)
    if !line.items.isEmpty, lineWidth + width - trailing > available {
      lines.append(line)
      line = InlineLine()
      lineWidth = measure(group, at: 0).width
    } else {
      lineWidth += width
    }
    line.items.append(contentsOf: group)
  }

  /// The width of a group placed `start` from the start of the line, and
  /// the width of the spaces at its end that would be removed or hang there.
  private func measure(
    _ items: [InlineItem],
    at start: Double
  ) -> (width: Double, trailing: Double) {
    var width = 0.0
    var trailing = 0.0
    for item in items {
      width += widths.width(of: item, at: start + width)
      switch item {
      case .text(let segment): trailing = segment.trailingSpaceWidth
      case .end, .forcedBreak: break
      case .atomic, .start, .tab: trailing = 0
      }
    }
    return (width, trailing)
  }
}

extension InlineItem {
  var isStart: Bool {
    if case .start = self { return true }
    return false
  }

  var isEnd: Bool {
    if case .end = self { return true }
    return false
  }
}
