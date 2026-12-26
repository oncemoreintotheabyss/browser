import StyleOutput

/// The explicit grid on one axis: its tracks' sizes and the names of its lines.
///
/// [CSS Grid Layout 2, section 7.1](https://drafts.csswg.org/css-grid-2/#explicit-grids)
struct ExplicitGridAxis {
  /// The sizes `grid-template-rows` or `grid-template-columns` gives, each `repeat()` written out.
  let sizes: [GridTrackSize]
  /// The names of each line, from the first to the last: one more than there are tracks.
  let lineNames: [[String]]

  /// The tracks a `repeat(auto-fit, …)` makes, empty when there is none.
  let autoFitTracks: Range<Int>

  /// How many explicit tracks there are.
  var count: Int { lineNames.count - 1 }

  /// The explicit grid of a template, its `auto-fill` or `auto-fit` repetition repeated
  /// `repetitions` times, and of the named areas' tracks on this axis.
  ///
  /// "The size of the explicit grid is determined by the larger of the number of rows/columns
  /// defined by grid-template-areas and the number of rows/columns sized by
  /// grid-template-rows/grid-template-columns. Any rows/columns defined by grid-template-areas
  /// but not sized by grid-template-rows/grid-template-columns take their size from the
  /// grid-auto-rows/grid-auto-columns properties." Each named area gives its first line the
  /// name `<area>-start` and its last `<area>-end` (section 7.3.2).
  init(template: GridTrackList, areas: [String: Range<Int>], areaTracks: Int, repetitions: Int) {
    sizes = template.sizes(autoRepetitions: repetitions)
    var names = template.lineNames(autoRepetitions: repetitions)
    if names.count <= areaTracks {
      names += Array(repeating: [], count: areaTracks + 1 - names.count)
    }
    for (name, tracks) in areas.sorted(by: { $0.key < $1.key }) {
      names[tracks.lowerBound].append(name + "-start")
      names[tracks.upperBound].append(name + "-end")
    }
    lineNames = names
    autoFitTracks = Self.autoFitTracks(of: template, autoRepetitions: repetitions)
  }

  /// "With auto-fit, … any empty repeated tracks are collapsed. An empty track is one with no
  /// in-flow grid items placed into or spanning across it." (Section 7.2.3.2.) Tracks are
  /// counted from the implicit grid's first, `leading` tracks before the explicit grid's.
  func collapsedTracks(occupied: [Range<Int>], leading: Int = 0) -> Set<Int> {
    let tracks = autoFitTracks.map { $0 + leading }
    return Set(tracks.filter { track in !occupied.contains { $0.contains(track) } })
  }

  private static func autoFitTracks(of template: GridTrackList, autoRepetitions: Int)
    -> Range<Int>
  {
    let components = template.components
    let index = components.firstIndex { component in
      guard case .repetition(let repetition) = component else { return false }
      return repetition.count == .autoFit
    }
    guard let index else { return 0..<0 }
    let before = GridTrackList(components: Array(components[..<index]))
    let repeated = GridTrackList(components: [components[index]])
    let start = before.sizes(autoRepetitions: autoRepetitions).count
    return start..<(start + repeated.sizes(autoRepetitions: autoRepetitions).count)
  }

  /// The explicit columns of a grid container's style, in a content box `available` wide, or
  /// when that is not definite, at least `minimum` wide.
  static func columns(
    of style: ComputedStyle, available: Double?, minimum: Double? = nil, gap: Double
  ) -> Self {
    let areas = style.gridTemplateAreas
    let template = style.gridTemplateColumns
    return Self(
      template: template, areas: areas.namedAreas.mapValues(\.columns),
      areaTracks: areas.rows.first?.count ?? 0,
      repetitions: template.autoRepetitions(available: available, minimum: minimum, gap: gap))
  }

  /// The explicit rows of a grid container's style, in a content box `available` tall, or
  /// when that is not definite, held by the `max-height` or `min-height` in `heights`.
  static func rows(
    of style: ComputedStyle, available: Double?, heights: BlockHeight?, gap: Double
  ) -> Self {
    let areas = style.gridTemplateAreas
    let template = style.gridTemplateRows
    let minimum = heights.map(\.minimum).flatMap { $0 > 0 ? $0 : nil }
    let repetitions = template.autoRepetitions(
      available: available ?? heights?.maximum, minimum: minimum, gap: gap)
    return Self(
      template: template, areas: areas.namedAreas.mapValues(\.rows),
      areaTracks: areas.rows.count, repetitions: repetitions)
  }

  /// The first line named for an area's edge: `<name>-start` or `<name>-end`.
  func areaEdge(_ name: String, isStart: Bool) -> Int? {
    lines(named: name + (isStart ? "-start" : "-end")).first
  }

  /// The line a line number names, counted from 0: a positive number from the start, a
  /// negative one from the end of the explicit grid, before which it is negative.
  func line(_ number: Int) -> Int {
    number > 0 ? number - 1 : count + 1 + number
  }

  /// The `number`th line named `name`, from the end when negative. "If not enough lines with
  /// that name exist, all implicit grid lines are assumed to have that name for the purpose of
  /// finding this position" (section 8.3), past the end or before the start.
  func line(_ number: Int, named name: String) -> Int {
    let named = lines(named: name)
    if number > 0 {
      return number <= named.count ? named[number - 1] : count + number - named.count
    }
    let back = -number
    return back <= named.count ? named[named.count - back] : named.count - back
  }

  /// The `count`th line named `name` after `start`, implicit lines past the explicit grid
  /// taking the name when there are not enough.
  func line(after start: Int, count: Int, named name: String) -> Int {
    let named = lines(named: name).filter { $0 > start }
    if count <= named.count { return named[count - 1] }
    return max(start, self.count) + count - named.count
  }

  /// The `count`th line named `name` before `end`, implicit lines before the explicit grid
  /// taking the name when there are not enough, which makes it negative.
  func line(before end: Int, count: Int, named name: String) -> Int {
    let named = lines(named: name).filter { $0 < end }
    if count <= named.count { return named[named.count - count] }
    return min(end, 0) - (count - named.count)
  }

  /// The explicit lines named `name`, in order.
  private func lines(named name: String) -> [Int] {
    lineNames.indices.filter { lineNames[$0].contains(name) }
  }
}
