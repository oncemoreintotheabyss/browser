extension IntrinsicWidths {
  /// A grid container's min-content and max-content widths: its columns
  /// sized with no definite space from its items' min-content and
  /// max-content contributions, with the gaps (CSS Grid Layout 2, section
  /// 12.1, in its simple form).
  func gridContentSizes(of box: Box) -> IntrinsicSizes {
    let items = GridLayout.items(of: box)
    guard !items.isEmpty else { return .zero }
    let gap = GridLayout.gap(box.style.columnGap, basis: nil)
    let templateColumns = box.style.gridTemplateColumns.explicitSizes(available: nil, gap: gap)
    let templateRows = box.style.gridTemplateRows.explicitSizes(available: nil, gap: 0)
    let placement = GridPlacement(
      items: items, container: box.style, explicitColumns: templateColumns.count,
      explicitRows: templateRows.count)
    let tracks = GridLayout.tracks(
      templateColumns, auto: box.style.gridAutoColumns, count: placement.columnCount)
    let contributions = zip(items, placement.areas).map { item, area in
      let sizes = contribution(of: item)
      return GridTrackSizing.Contribution(
        tracks: area.columns, minimum: sizes.minimum, maximum: sizes.maximum)
    }
    func width(_ pick: (GridTrackSizing.Contribution) -> Double) -> Double {
      let narrowed = contributions.map {
        GridTrackSizing.Contribution(tracks: $0.tracks, minimum: pick($0), maximum: pick($0))
      }
      let sizes = GridTrackSizing(
        sizes: tracks, available: nil, gap: gap, stretchesAutoTracks: false
      )
      .resolve(narrowed)
      return sizes.reduce(0, +) + gap * Double(max(0, sizes.count - 1))
    }
    return IntrinsicSizes(minimum: width(\.minimum), maximum: width(\.maximum))
  }
}
