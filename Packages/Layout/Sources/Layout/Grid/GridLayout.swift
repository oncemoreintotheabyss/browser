import DisplayList
import StyleOutput

/// Lays out a grid container's contents: its items placed in the grid,
/// its columns sized from them, each item laid out at its area's width,
/// its rows sized from the items' heights, and each item aligned in its
/// area.
///
/// [CSS Grid Layout 2, section 11](https://drafts.csswg.org/css-grid-2/#layout-algorithm)
///
/// The container is sized as a block box is; this places what is inside
/// its content box. Items are blocks that establish their own formatting
/// contexts (`Box.isGridItem`).
struct GridLayout {
  let blockLayout: BlockLayout
  let container: Box
  /// The container's content box: its width, and its height when definite.
  let inside: ContainingBlock

  private var style: ComputedStyle { container.style }

  func layout(contentOrigin: Point) -> BlockContents {
    let items = Self.items(of: container)
    let columnGap = Self.gap(style.columnGap, basis: inside.width)
    let rowGap = Self.gap(style.rowGap, basis: inside.height)
    let explicitColumns = ExplicitGridAxis(
      template: style.gridTemplateColumns, available: inside.width, gap: columnGap)
    let explicitRows = ExplicitGridAxis(
      template: style.gridTemplateRows, available: inside.height, gap: rowGap)
    let templateColumns = explicitColumns.sizes
    let templateRows = explicitRows.sizes
    let placement = GridPlacement(
      items: items, container: style, columns: explicitColumns, rows: explicitRows)
    let widths = IntrinsicWidths(measurer: blockLayout.measurer)
    let columns = GridTrackSizing(
      sizes: Self.tracks(
        templateColumns, auto: style.gridAutoColumns, count: placement.columnCount),
      available: inside.width, gap: columnGap,
      stretchesAutoTracks: [.normal, .stretch].contains(style.justifyContent.keyword)
    ).resolve(
      zip(items, placement.areas).map { item, area in
        let sizes = widths.contribution(of: item)
        return .init(tracks: area.columns, minimum: sizes.minimum, maximum: sizes.maximum)
      })
    var placed = zip(items, placement.areas).map { item, area in
      GridItemLayout(layout: self, item: item, area: area, columns: columns, columnGap: columnGap)
    }
    let rows = GridTrackSizing(
      sizes: Self.tracks(templateRows, auto: style.gridAutoRows, count: placement.rowCount),
      available: inside.height, gap: rowGap,
      stretchesAutoTracks: [.normal, .stretch].contains(style.alignContent.keyword)
    ).resolve(
      placed.map { .init(tracks: $0.area.rows, minimum: $0.outerHeight, maximum: $0.outerHeight) })
    var contents = BlockContents()
    for index in placed.indices {
      placed[index].place(rows: rows, rowGap: rowGap, origin: contentOrigin)
      if let fragment = placed[index].fragment { contents.fragments.append(.box(fragment)) }
    }
    contents.height = inside.height ?? (rows.reduce(0, +) + rowGap * Double(max(0, rows.count - 1)))
    contents.hasInFlowChildren = !items.isEmpty
    contents.hasOnlyCollapsedThroughChildren = items.isEmpty
    return contents
  }

  /// The grid items in order-modified document order (section 5.4).
  static func items(of container: Box) -> [Box] {
    container.children.filter(\.isGridItem).enumerated().sorted {
      ($0.element.style.order, $0.offset) < ($1.element.style.order, $1.offset)
    }.map(\.element)
  }

  /// `count` tracks: the template's, then the auto sizes repeated.
  static func tracks(_ template: [GridTrackSize], auto: [GridTrackSize], count: Int)
    -> [GridTrackSize]
  {
    let implicit = auto.isEmpty ? [GridTrackSize.auto] : auto
    return (0..<max(count, template.count)).map { index in
      index < template.count ? template[index] : implicit[(index - template.count) % implicit.count]
    }
  }

  /// A gap: `normal` is 0 in a grid, and a percentage of an indefinite
  /// size is 0.
  static func gap(_ value: Gap, basis: Double?) -> Double {
    guard case .lengthPercentage(let length) = value else { return 0 }
    guard let basis else { return length.hasPercentage ? 0 : length.resolved(against: 0) }
    return length.resolved(against: basis)
  }
}
