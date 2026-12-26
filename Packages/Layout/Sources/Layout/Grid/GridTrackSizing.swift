import StyleOutput

/// The track sizing algorithm for one axis, in a simplified form of
/// [CSS Grid Layout 2, section 12](https://drafts.csswg.org/css-grid-2/#algo-track-sizing):
/// fixed sizes first; then intrinsic minimums and maximums from the items
/// in each track (min-content and max-content contributions, an item
/// spanning several tracks sharing what they lack equally); then free
/// space handed out up to each track's growth limit; then `fr` tracks
/// sharing what is left; then `auto` tracks stretched over the rest. With
/// no definite space, tracks take their growth limits and `fr` tracks the
/// largest of their items' contributions per `fr`.
struct GridTrackSizing {
  /// An item on this axis: the tracks it spans and its outer min-content
  /// and max-content sizes.
  struct Contribution {
    var tracks: Range<Int>
    var minimum: Double
    var maximum: Double
  }

  let sizes: [GridTrackSize]
  /// The space for the tracks and the gaps between them, when definite.
  let available: Double?
  let gap: Double
  /// Whether `auto` tracks stretch over leftover space (`justify-content`
  /// or `align-content` is `normal` or `stretch`).
  let stretchesAutoTracks: Bool
  /// The empty `auto-fit` tracks, which are sized as `0px` with the gaps beside them collapsed.
  var collapsed: Set<Int> = []

  func resolve(_ contributions: [Contribution]) -> GridTracks {
    GridTracks(sizes: resolvedSizes(contributions), gap: gap, collapsed: collapsed)
  }

  /// The gaps between the tracks that are not collapsed.
  private var gaps: Double {
    gap * Double(max(0, sizes.count - collapsed.count - 1))
  }

  private func resolvedSizes(_ contributions: [Contribution]) -> [Double] {
    let functions = sizes.indices.map { index in
      collapsed.contains(index)
        ? (minimum: TrackBreadth.length(.zero), maximum: TrackBreadth.length(.zero))
        : Self.functions(sizes[index])
    }
    var base = functions.map { fixed($0.minimum) ?? 0 }
    var growth = functions.map { fixed($0.maximum) ?? (Self.isFlex($0.maximum) ? 0 : .infinity) }
    for item in contributions.sorted(by: { $0.tracks.count < $1.tracks.count }) {
      let tracks = Array(item.tracks.filter { $0 < sizes.count })
      guard !tracks.isEmpty,
        !tracks.contains(where: { Self.isFlex(functions[$0].maximum) && item.tracks.count > 1 })
      else { continue }
      // A `max-content` minimum takes the item's max-content size, a
      // `min-content` maximum its min-content size.
      let neededMinimum =
        tracks.contains { functions[$0].minimum == .maxContent } ? item.maximum : item.minimum
      share(neededMinimum, over: tracks, into: &base) { fixed(functions[$0].minimum) == nil }
      let maximums = tracks.filter {
        fixed(functions[$0].maximum) == nil && !Self.isFlex(functions[$0].maximum)
      }
      for index in maximums where growth[index] == .infinity { growth[index] = 0 }
      let neededMaximum =
        maximums.allSatisfy { functions[$0].maximum == .minContent } ? item.minimum : item.maximum
      share(neededMaximum, over: maximums, into: &growth) { _ in true }
    }
    for index in sizes.indices {
      if case .fitContent(let limit) = sizes[index] {
        growth[index] = min(growth[index], limit.resolved(against: available ?? 0))
      }
      if growth[index] == .infinity { growth[index] = base[index] }
      growth[index] = max(growth[index], base[index])
    }
    var result = grow(base, to: growth, functions: functions)
    flex(&result, functions: functions, contributions: contributions)
    stretch(&result, functions: functions)
    return result
  }

  /// Gives tracks that `accepts` what `needed` exceeds their sum by,
  /// equally, in 64ths of a pixel, the last of them taking what is left
  /// over. Shares in 64ths add up to `needed` exactly where a share such as
  /// a 27th does not, so an item sized to its tracks still fits what it
  /// measured (browsers size tracks in such units too).
  private func share(
    _ needed: Double, over tracks: [Int], into values: inout [Double], accepts: (Int) -> Bool
  ) {
    let open = tracks.filter(accepts)
    guard let last = open.last else { return }
    let current = tracks.reduce(0.0) { $0 + values[$1] } + gap * Double(tracks.count - 1)
    let extra = needed - current
    guard extra > 0 else { return }
    let each = (extra * 64 / Double(open.count)).rounded(.down) / 64
    for index in open { values[index] += each }
    values[last] += extra - each * Double(open.count)
  }

  /// Section 12.6, maximize tracks: free space shared equally up to each
  /// track's growth limit; all of it with no definite space.
  private func grow(
    _ base: [Double], to growth: [Double],
    functions: [(minimum: TrackBreadth, maximum: TrackBreadth)]
  ) -> [Double] {
    guard let available else { return growth }
    var result = base
    var free = available - result.reduce(0, +) - gaps
    while free > 1e-9 {
      let open = result.indices.filter { result[$0] < growth[$0] - 1e-9 }
      guard !open.isEmpty else { break }
      let share = free / Double(open.count)
      for index in open {
        let added = min(share, growth[index] - result[index])
        result[index] += added
        free -= added
      }
    }
    return result
  }

  /// Section 12.7, expand flexible tracks: the leftover space, or with no
  /// definite space the largest contribution per `fr`, times each `fr`.
  private func flex(
    _ result: inout [Double], functions: [(minimum: TrackBreadth, maximum: TrackBreadth)],
    contributions: [Contribution]
  ) {
    let flexible = result.indices.filter { Self.isFlex(functions[$0].maximum) }
    guard !flexible.isEmpty else { return }
    let factor = { (index: Int) -> Double in
      if case .flex(let value) = functions[index].maximum { value } else { 0 }
    }
    var frSize: Double
    if let available {
      var inflexible = Set(result.indices).subtracting(flexible)
      repeat {
        let used = inflexible.reduce(0.0) { $0 + result[$1] } + gaps
        let flexSum = max(
          1, flexible.filter { !inflexible.contains($0) }.reduce(0.0) { $0 + factor($1) })
        frSize = max(0, available - used) / flexSum
        let tooSmall = flexible.filter {
          !inflexible.contains($0) && result[$0] > frSize * factor($0)
        }
        guard !tooSmall.isEmpty else { break }
        inflexible.formUnion(tooSmall)
      } while true
    } else {
      frSize =
        contributions.filter { $0.tracks.count == 1 && flexible.contains($0.tracks.lowerBound) }
        .map { $0.maximum / max(1, factor($0.tracks.lowerBound)) }.max() ?? 0
    }
    for index in flexible { result[index] = max(result[index], frSize * factor(index)) }
  }

  /// Section 12.8, stretch `auto` tracks over what is left.
  private func stretch(
    _ result: inout [Double], functions: [(minimum: TrackBreadth, maximum: TrackBreadth)]
  ) {
    guard stretchesAutoTracks, let available else { return }
    let autos = result.indices.filter { functions[$0].maximum == .auto }
    let free = available - result.reduce(0, +) - gaps
    guard free > 0, !autos.isEmpty else { return }
    for index in autos { result[index] += free / Double(autos.count) }
  }

  /// A size's minimum and maximum sizing functions (section 7.2): a single
  /// `fr` has `auto` as its minimum, and `fit-content()` is `auto` with a
  /// limit applied to its maximum.
  private static func functions(_ size: GridTrackSize) -> (
    minimum: TrackBreadth, maximum: TrackBreadth
  ) {
    switch size {
    case .breadth(.flex(let value)): (.auto, .flex(value))
    case .breadth(let breadth): (breadth, breadth)
    case .minmax(let minimum, let maximum): (minimum, maximum)
    case .fitContent: (.auto, .maxContent)
    }
  }

  /// A fixed breadth's size; nil for an intrinsic or flexible one, and for
  /// a percentage with no definite space.
  private func fixed(_ breadth: TrackBreadth) -> Double? {
    guard case .length(let length) = breadth else { return nil }
    if length.hasPercentage, available == nil { return nil }
    return length.resolved(against: available ?? 0)
  }

  private static func isFlex(_ breadth: TrackBreadth) -> Bool {
    if case .flex = breadth { true } else { false }
  }
}
