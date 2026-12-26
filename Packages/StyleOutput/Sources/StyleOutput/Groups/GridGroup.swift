/// The properties of grid layout: a grid container's tracks and how it
/// places items, and where each item goes and how it is justified. None of
/// them inherit.
struct GridGroup: Hashable, Sendable {
  var gridAutoColumns: [GridTrackSize] = [.auto]
  var gridAutoFlow = GridAutoFlow.row
  var gridAutoRows: [GridTrackSize] = [.auto]
  var gridColumnEnd = GridLine.auto
  var gridColumnStart = GridLine.auto
  var gridRowEnd = GridLine.auto
  var gridRowStart = GridLine.auto
  var gridTemplateAreas = GridTemplateAreas.none
  var gridTemplateColumns = GridTrackList.none
  var gridTemplateRows = GridTrackList.none
  var justifyItems = ItemAlignment.normal
  var justifySelf = ItemAlignment.auto

  init() {}

  init(from container: KeyedDecodingContainer<StyleProperty>) throws {
    gridAutoColumns = try container.value(of: .gridAutoColumns, default: gridAutoColumns)
    gridAutoFlow = try container.value(of: .gridAutoFlow, default: gridAutoFlow)
    gridAutoRows = try container.value(of: .gridAutoRows, default: gridAutoRows)
    gridColumnEnd = try container.value(of: .gridColumnEnd, default: gridColumnEnd)
    gridColumnStart = try container.value(of: .gridColumnStart, default: gridColumnStart)
    gridRowEnd = try container.value(of: .gridRowEnd, default: gridRowEnd)
    gridRowStart = try container.value(of: .gridRowStart, default: gridRowStart)
    gridTemplateAreas = try container.value(of: .gridTemplateAreas, default: gridTemplateAreas)
    gridTemplateColumns = try container.value(
      of: .gridTemplateColumns, default: gridTemplateColumns)
    gridTemplateRows = try container.value(of: .gridTemplateRows, default: gridTemplateRows)
    justifyItems = try container.value(of: .justifyItems, default: justifyItems)
    justifySelf = try container.value(of: .justifySelf, default: justifySelf)
  }

  func encode(to container: inout KeyedEncodingContainer<StyleProperty>) throws {
    let initial = Self()
    try container.encode(gridAutoColumns, as: .gridAutoColumns, unless: initial.gridAutoColumns)
    try container.encode(gridAutoFlow, as: .gridAutoFlow, unless: initial.gridAutoFlow)
    try container.encode(gridAutoRows, as: .gridAutoRows, unless: initial.gridAutoRows)
    try container.encode(gridColumnEnd, as: .gridColumnEnd, unless: initial.gridColumnEnd)
    try container.encode(gridColumnStart, as: .gridColumnStart, unless: initial.gridColumnStart)
    try container.encode(gridRowEnd, as: .gridRowEnd, unless: initial.gridRowEnd)
    try container.encode(gridRowStart, as: .gridRowStart, unless: initial.gridRowStart)
    try container.encode(
      gridTemplateAreas, as: .gridTemplateAreas, unless: initial.gridTemplateAreas)
    try container.encode(
      gridTemplateColumns, as: .gridTemplateColumns, unless: initial.gridTemplateColumns)
    try container.encode(gridTemplateRows, as: .gridTemplateRows, unless: initial.gridTemplateRows)
    try container.encode(justifyItems, as: .justifyItems, unless: initial.justifyItems)
    try container.encode(justifySelf, as: .justifySelf, unless: initial.justifySelf)
  }
}

extension ComputedStyle {
  /// `grid-auto-columns`, the sizes implicit columns repeat. Initial value:
  /// `auto`.
  public var gridAutoColumns: [GridTrackSize] {
    get { grid.value.gridAutoColumns }
    set { grid.value.gridAutoColumns = newValue }
  }

  /// `grid-auto-flow`. Initial value: `row`.
  public var gridAutoFlow: GridAutoFlow {
    get { grid.value.gridAutoFlow }
    set { grid.value.gridAutoFlow = newValue }
  }

  /// `grid-auto-rows`, the sizes implicit rows repeat. Initial value: `auto`.
  public var gridAutoRows: [GridTrackSize] {
    get { grid.value.gridAutoRows }
    set { grid.value.gridAutoRows = newValue }
  }

  /// `grid-column-end`. Initial value: `auto`.
  public var gridColumnEnd: GridLine {
    get { grid.value.gridColumnEnd }
    set { grid.value.gridColumnEnd = newValue }
  }

  /// `grid-column-start`. Initial value: `auto`.
  public var gridColumnStart: GridLine {
    get { grid.value.gridColumnStart }
    set { grid.value.gridColumnStart = newValue }
  }

  /// `grid-row-end`. Initial value: `auto`.
  public var gridRowEnd: GridLine {
    get { grid.value.gridRowEnd }
    set { grid.value.gridRowEnd = newValue }
  }

  /// `grid-row-start`. Initial value: `auto`.
  public var gridRowStart: GridLine {
    get { grid.value.gridRowStart }
    set { grid.value.gridRowStart = newValue }
  }

  /// `grid-template-areas`. Initial value: `none`.
  public var gridTemplateAreas: GridTemplateAreas {
    get { grid.value.gridTemplateAreas }
    set { grid.value.gridTemplateAreas = newValue }
  }

  /// `grid-template-columns`, its line names and `repeat()`s as written.
  /// Initial value: `none`.
  public var gridTemplateColumns: GridTrackList {
    get { grid.value.gridTemplateColumns }
    set { grid.value.gridTemplateColumns = newValue }
  }

  /// `grid-template-rows`, its line names and `repeat()`s as written.
  /// Initial value: `none`.
  public var gridTemplateRows: GridTrackList {
    get { grid.value.gridTemplateRows }
    set { grid.value.gridTemplateRows = newValue }
  }

  /// `justify-items`. Initial value: `legacy` (computed as `normal` on the
  /// root and where the parent's is not `legacy`).
  public var justifyItems: ItemAlignment {
    get { grid.value.justifyItems }
    set { grid.value.justifyItems = newValue }
  }

  /// `justify-self`. Initial value: `auto`.
  public var justifySelf: ItemAlignment {
    get { grid.value.justifySelf }
    set { grid.value.justifySelf = newValue }
  }
}
