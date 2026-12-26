import StyleOutput

/// One axis of an item's placement: a definite range of tracks, or a span
/// to be placed automatically.
///
/// [CSS Grid Layout 2, section 8.3](https://drafts.csswg.org/css-grid-2/#line-placement), with
/// section 8.3.1's conflict handling: "If the start line is equal to the end line, remove the
/// end line." "If the placement for a grid item contains two lines, and the start line is
/// further end-ward than the end line, swap the two lines." "If the placement contains two
/// spans, remove the one contributed by the end grid-placement property." "If the placement
/// contains only a span for a named line, replace it with a span of 1."
///
/// Lines are counted from 0 here. A line before the first is not made: an item that would
/// start there is moved to start at the first, keeping its span (#872).
struct Span {
  /// The tracks, when the position is definite.
  let range: Range<Int>?
  /// How many tracks it spans.
  let count: Int

  /// How far it reaches into the grid: its end when definite, else its span.
  var extent: Int { range?.upperBound ?? count }

  /// From two placement properties and the explicit grid on the axis.
  init(start: GridLine, end: GridLine, axis: ExplicitGridAxis) {
    switch (Side(start, isStart: true, axis: axis), Side(end, isStart: false, axis: axis)) {
    case (.line(let first), .line(let last)):
      let (low, high) = (max(0, first), max(0, last))
      range = low == high ? low..<(low + 1) : min(low, high)..<max(low, high)
    case (.line(let first), .span(let tracks, let name)):
      let low = max(0, first)
      let high = name.map { axis.line(after: low, count: tracks, named: $0) } ?? low + tracks
      range = low..<high
    case (.line(let first), .auto):
      range = max(0, first)..<(max(0, first) + 1)
    case (.span(let tracks, let name), .line(let last)):
      let high = max(0, last)
      let low = name.map { axis.line(before: high, count: tracks, named: $0) } ?? high - tracks
      range = low < 0 ? 0..<(high - low) : low..<high
    case (.auto, .line(let last)):
      let high = max(last, 1)
      range = (high - 1)..<high
    case (.span(let tracks, let name), .span), (.span(let tracks, let name), .auto),
      (.auto, .span(let tracks, let name)):
      range = nil
      count = name == nil ? tracks : 1
      return
    case (.auto, .auto):
      range = nil
      count = 1
      return
    }
    count = range?.count ?? 1
  }

  /// One placement property with its line resolved in the explicit grid.
  private enum Side {
    case auto
    /// A line, counted from 0; negative before the explicit grid.
    case line(Int)
    /// A span of `count` tracks, or to the `count`th line named `name`.
    case span(Int, name: String?)

    /// A name alone is the area's edge, `<name>-start` for a start and `<name>-end` for an
    /// end, when a line has that name, and the first line named `name` otherwise.
    init(_ line: GridLine, isStart: Bool, axis: ExplicitGridAxis) {
      switch line {
      case .auto: self = .auto
      case .line(let number): self = .line(axis.line(number))
      case .named(let name, let number?): self = .line(axis.line(number, named: name))
      case .named(let name, nil):
        self = .line(axis.areaEdge(name, isStart: isStart) ?? axis.line(1, named: name))
      case .span(let count): self = .span(count, name: nil)
      case .namedSpan(let name, let count): self = .span(count, name: name)
      }
    }
  }
}
