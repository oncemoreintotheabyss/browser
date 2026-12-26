import StyleOutput

/// One axis of an item's placement: a definite range of tracks, or a span
/// to be placed automatically.
struct Span {
  /// The tracks, when the position is definite.
  let range: Range<Int>?
  /// How many tracks it spans.
  let count: Int

  /// How far it reaches into the grid: its end when definite, else its span.
  var extent: Int { range?.upperBound ?? count }

  /// Section 8.3: from two placement properties and the explicit grid on
  /// the axis.
  init(start: GridLine, end: GridLine, axis: ExplicitGridAxis) {
    let explicit = axis.count
    func index(_ line: Int) -> Int {
      let resolved = line > 0 ? line : explicit + 2 + line
      return max(1, resolved) - 1
    }
    switch (Line(start), Line(end)) {
    case (.line(let first), .line(let last)):
      let (low, high) = (index(first), index(last))
      range = low == high ? low..<(low + 1) : min(low, high)..<max(low, high)
    case (.line(let first), .span(let tracks)):
      range = index(first)..<(index(first) + tracks)
    case (.line(let first), .auto):
      range = index(first)..<(index(first) + 1)
    case (.span(let tracks), .line(let last)):
      let high = max(index(last), tracks)
      range = (high - tracks)..<high
    case (.auto, .line(let last)):
      let high = max(index(last), 1)
      range = (high - 1)..<high
    case (.span(let first), .span), (.span(let first), .auto):
      range = nil
      count = first
      return
    case (.auto, .span(let last)):
      range = nil
      count = last
      return
    case (.auto, .auto):
      range = nil
      count = 1
      return
    }
    count = range?.count ?? 1
  }

  /// A placement property as this places it: a named line as `auto` and a
  /// named span as a span of its count, since line names are not resolved
  /// yet (#871).
  private enum Line {
    case auto
    case line(Int)
    case span(Int)

    init(_ line: GridLine) {
      switch line {
      case .auto, .named: self = .auto
      case .line(let number): self = .line(number)
      case .span(let count), .namedSpan(_, let count): self = .span(count)
      }
    }
  }
}
