/// The inherited properties of tables and their parts. `table-layout` does
/// not inherit, so it is in `BoxGroup`.
struct TableGroup: Hashable, Sendable {
  var borderCollapse = BorderCollapse.separate
  var borderSpacing = BorderSpacing.zero
  var captionSide = CaptionSide.top
  var emptyCells = EmptyCells.show

  init() {}

  init(from container: KeyedDecodingContainer<StyleProperty>) throws {
    borderCollapse = try container.value(of: .borderCollapse, default: borderCollapse)
    borderSpacing = try container.value(of: .borderSpacing, default: borderSpacing)
    captionSide = try container.value(of: .captionSide, default: captionSide)
    emptyCells = try container.value(of: .emptyCells, default: emptyCells)
  }

  func encode(to container: inout KeyedEncodingContainer<StyleProperty>) throws {
    let initial = Self()
    try container.encode(borderCollapse, as: .borderCollapse, unless: initial.borderCollapse)
    try container.encode(borderSpacing, as: .borderSpacing, unless: initial.borderSpacing)
    try container.encode(captionSide, as: .captionSide, unless: initial.captionSide)
    try container.encode(emptyCells, as: .emptyCells, unless: initial.emptyCells)
  }
}

extension ComputedStyle {
  /// `border-collapse`, whether a table's cells share their borders.
  /// Initial value: `separate`.
  public var borderCollapse: BorderCollapse {
    get { table.value.borderCollapse }
    set { table.value.borderCollapse = newValue }
  }

  /// `border-spacing`, how far apart a table's cells are. It counts only
  /// where `border-collapse` is `separate`. Initial value: 0.
  public var borderSpacing: BorderSpacing {
    get { table.value.borderSpacing }
    set { table.value.borderSpacing = newValue }
  }

  /// `caption-side`, where a table's caption goes. Initial value: `top`.
  public var captionSide: CaptionSide {
    get { table.value.captionSide }
    set { table.value.captionSide = newValue }
  }

  /// `empty-cells`, whether cells with nothing in them are drawn. Initial
  /// value: `show`.
  public var emptyCells: EmptyCells {
    get { table.value.emptyCells }
    set { table.value.emptyCells = newValue }
  }
}
