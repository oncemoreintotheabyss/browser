import StyleOutput

extension IntrinsicWidths {
  /// A grid container's min-content and max-content widths: its columns
  /// sized with no definite space from its items' min-content and
  /// max-content contributions, with the gaps (CSS Grid Layout 2, section
  /// 12.1, in its simple form).
  func gridContentSizes(of box: Box) -> IntrinsicSizes {
    let items = GridLayout.items(of: box)
    guard !items.isEmpty else { return .zero }
    let gap = GridLayout.gap(box.style.columnGap, basis: nil)
    let limits = repetitionLimits(of: box.style)
    let explicitColumns = ExplicitGridAxis.columns(
      of: box.style, available: limits.maximum, minimum: limits.minimum, gap: gap)
    let explicitRows = ExplicitGridAxis.rows(
      of: box.style, available: nil, heights: nil, gap: 0)
    let placement = GridPlacement(
      items: items, container: box.style, columns: explicitColumns, rows: explicitRows)
    let tracks = GridLayout.tracks(
      explicitColumns.sizes, auto: box.style.gridAutoColumns, count: placement.columnCount,
      leading: placement.leadingColumns)
    let collapsed = explicitColumns.collapsedTracks(
      occupied: placement.areas.map(\.columns), leading: placement.leadingColumns)
    let contributions = zip(items, placement.areas).map { item, area in
      let sizes = contribution(of: item)
      return GridTrackSizing.Contribution(
        tracks: area.columns, minimum: sizes.minimum, maximum: sizes.maximum)
    }
    func width(_ pick: (GridTrackSizing.Contribution) -> Double) -> Double {
      let narrowed = contributions.map {
        GridTrackSizing.Contribution(tracks: $0.tracks, minimum: pick($0), maximum: pick($0))
      }
      return GridTrackSizing(
        sizes: tracks, available: nil, gap: gap, stretchesAutoTracks: false, collapsed: collapsed
      )
      .resolve(narrowed).total
    }
    return IntrinsicSizes(minimum: width(\.minimum), maximum: width(\.maximum))
  }

  /// The content-box widths an `auto-fill` or `auto-fit` column repetition is counted against
  /// when the grid's width comes from its contents.
  ///
  /// [CSS Grid Layout 2, section 7.2.3.2](https://drafts.csswg.org/css-grid-2/#auto-repeat):
  /// "if the grid container has a definite size or max size in the relevant axis, then the
  /// number of repetitions is the largest possible positive integer that does not cause the
  /// grid to overflow the content box of its grid container [...] Otherwise, if the grid
  /// container has a definite min size in the relevant axis, the number of repetitions is the
  /// smallest possible positive integer that fulfills that minimum requirement." A `width` or
  /// `max-width` length is the first, raised to the `min-width` (CSS 2, section 10.4); a
  /// `min-width` length alone the second. A percentage resolves against `containingBlockWidth`
  /// when the layout of this box knows it, and counts as none otherwise, as everywhere in
  /// intrinsic widths.
  private func repetitionLimits(of style: ComputedStyle) -> (maximum: Double?, minimum: Double?) {
    let edges = BoxEdges(style: style, containingBlockWidth: containingBlockWidth ?? 0)
    func contentWidth(_ value: LengthPercentage?) -> Double? {
      guard let value else { return nil }
      if value.hasPercentage, containingBlockWidth == nil { return nil }
      let width = value.resolved(against: containingBlockWidth ?? 0)
      return max(0, style.boxSizing == .borderBox ? width - edges.horizontal : width)
    }
    let minimum = contentWidth(style.minWidth.lengthPercentage).flatMap { $0 > 0 ? $0 : nil }
    guard
      let maximum = contentWidth(style.width.lengthPercentage)
        ?? contentWidth(style.maxWidth.lengthPercentage)
    else { return (nil, minimum) }
    return (max(maximum, minimum ?? 0), nil)
  }
}
