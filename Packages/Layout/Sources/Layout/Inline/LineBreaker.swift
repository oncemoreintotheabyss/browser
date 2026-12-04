/// The items of one line, before they are placed.
struct InlineLine: Sendable {
  var items: [InlineItem] = []

  /// Whether the line ends with a preserved line feed.
  var endsWithForcedBreak = false
}

/// What the line breaker tells about the floats it meets.
protocol LineFloatHandling {
  /// A float met while filling a line, whose content so far takes
  /// `usedWidth`. Answers the width the line has from now on, or nil when
  /// it has not changed.
  mutating func floatMet(_ index: Int, usedWidth: Double) -> Double?
}

/// Breaks inline items into lines one at a time, greedily: each line takes
/// as much as fits, breaking at the last soft wrap opportunity before it
/// would overflow. Each line may have a width of its own, since floats
/// shorten some lines and not others.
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
///
/// The breaker is a value: copying it saves where it is, so a line can be
/// tried again lower down.
struct LineBreaker {
  let widths: InlineWidths
  let items: [InlineItem]

  /// The width of the line being filled.
  private var available = 0.0

  /// The next item to take.
  private var index = 0

  /// Lines that are complete and not handed out yet.
  private var finished: [InlineLine] = []

  private var line = InlineLine()
  private var lineWidth = 0.0
  private var group: [InlineItem] = []

  /// Whether the group ends at a soft wrap opportunity, so that the next
  /// item that is not the end of an inline box starts a new group.
  private var groupEndsAtOpportunity = false

  init(widths: InlineWidths, items: [InlineItem]) {
    self.widths = widths
    self.items = items
  }

  /// The next line, filled to `available`, or nil when every item is on a
  /// line. Content carried over from the previous line is on it whatever
  /// its width.
  mutating func nextLine<Floats: LineFloatHandling>(
    available: Double,
    floats: inout Floats
  ) -> InlineLine? {
    self.available = available
    while finished.isEmpty, index < items.count {
      let item = items[index]
      index += 1
      if case .float(let float) = item {
        if let width = floats.floatMet(float, usedWidth: usedWidth) {
          self.available = width
        }
      } else {
        take(item)
      }
    }
    if finished.isEmpty {
      commitGroup()
    }
    if finished.isEmpty, !line.items.isEmpty {
      finished.append(line)
      line = InlineLine()
      lineWidth = 0
    }
    return finished.isEmpty ? nil : finished.removeFirst()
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
      finished.append(line)
      line = InlineLine()
      lineWidth = 0
    case .text(let segment):
      group.append(item)
      groupEndsAtOpportunity = segment.breaksAfter
    case .tab(let tab):
      group.append(item)
      groupEndsAtOpportunity = tab.breaksAfter
    case .absolute, .end, .float, .start:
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
      finished.append(line)
      line = InlineLine()
      lineWidth = measure(group, at: 0).width
    } else {
      lineWidth += width
    }
    line.items.append(contentsOf: group)
  }

  /// The width of what is on the line so far, the group being gathered
  /// included, without the spaces that would be removed or hang at its
  /// start and end were the line to end here.
  private var usedWidth: Double {
    let items = line.items + group
    let (width, trailing) = measure(items, at: 0)
    return width - trailing - leadingSpaceWidth(of: items)
  }

  /// The width of the collapsible spaces at the start of `items`, which are
  /// removed at the start of a line (CSS Text 3, section 4.1.2).
  private func leadingSpaceWidth(of items: [InlineItem]) -> Double {
    var width = 0.0
    for item in items {
      switch item {
      case .absolute, .end, .float, .start:
        continue
      case .text(let segment) where segment.spacesCollapse:
        let text = TextSegmenter.removingLeadingSpaces(segment.text)
        guard text.isEmpty else {
          return width + segment.width - widths.measurer.width(of: text, in: segment.style)
        }
        width += segment.width
      case .atomic, .forcedBreak, .tab, .text:
        return width
      }
    }
    return width
  }

  /// The width of a group placed `start` from the start of the line, and
  /// the width of the spaces at its end that would be removed or hang
  /// there.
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
      case .absolute, .end, .float, .forcedBreak: break
      case .atomic, .start, .tab: trailing = 0
      }
    }
    return (width, trailing)
  }
}

/// Floats handled by nothing: for breaking content that has none, or whose
/// floats do not change the line.
struct IgnoredFloats: LineFloatHandling {
  mutating func floatMet(_ index: Int, usedWidth: Double) -> Double? { nil }
}

extension LineBreaker {
  /// Every line of `items` at one width, for content whose floats do not
  /// change the lines.
  static func lines(
    of items: [InlineItem],
    widths: InlineWidths,
    available: Double
  ) -> [InlineLine] {
    var breaker = LineBreaker(widths: widths, items: items)
    var floats = IgnoredFloats()
    var lines: [InlineLine] = []
    while let line = breaker.nextLine(available: available, floats: &floats) {
      lines.append(line)
    }
    return lines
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
