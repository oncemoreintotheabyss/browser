/// The properties of flex layout and box alignment: how a flex container
/// lays out its items, and how each item flexes and aligns. None of them
/// inherit.
struct FlexGroup: Hashable, Sendable {
  var alignContent = ContentDistribution.normal
  var alignItems = ItemAlignment.normal
  var alignSelf = ItemAlignment.auto
  var columnGap = Gap.normal
  var flexBasis = FlexBasis.auto
  var flexDirection = FlexDirection.row
  var flexGrow = 0.0
  var flexShrink = 1.0
  var flexWrap = FlexWrap.noWrap
  var justifyContent = ContentDistribution.normal
  var order = 0
  var rowGap = Gap.normal

  init() {}

  init(from container: KeyedDecodingContainer<StyleProperty>) throws {
    alignContent = try container.value(of: .alignContent, default: alignContent)
    alignItems = try container.value(of: .alignItems, default: alignItems)
    alignSelf = try container.value(of: .alignSelf, default: alignSelf)
    columnGap = try container.value(of: .columnGap, default: columnGap)
    flexBasis = try container.value(of: .flexBasis, default: flexBasis)
    flexDirection = try container.value(of: .flexDirection, default: flexDirection)
    flexGrow = try container.value(of: .flexGrow, default: flexGrow)
    flexShrink = try container.value(of: .flexShrink, default: flexShrink)
    flexWrap = try container.value(of: .flexWrap, default: flexWrap)
    justifyContent = try container.value(of: .justifyContent, default: justifyContent)
    order = try container.value(of: .order, default: order)
    rowGap = try container.value(of: .rowGap, default: rowGap)
  }

  func encode(to container: inout KeyedEncodingContainer<StyleProperty>) throws {
    let initial = Self()
    try container.encode(alignContent, as: .alignContent, unless: initial.alignContent)
    try container.encode(alignItems, as: .alignItems, unless: initial.alignItems)
    try container.encode(alignSelf, as: .alignSelf, unless: initial.alignSelf)
    try container.encode(columnGap, as: .columnGap, unless: initial.columnGap)
    try container.encode(flexBasis, as: .flexBasis, unless: initial.flexBasis)
    try container.encode(flexDirection, as: .flexDirection, unless: initial.flexDirection)
    try container.encode(flexGrow, as: .flexGrow, unless: initial.flexGrow)
    try container.encode(flexShrink, as: .flexShrink, unless: initial.flexShrink)
    try container.encode(flexWrap, as: .flexWrap, unless: initial.flexWrap)
    try container.encode(justifyContent, as: .justifyContent, unless: initial.justifyContent)
    try container.encode(order, as: .order, unless: initial.order)
    try container.encode(rowGap, as: .rowGap, unless: initial.rowGap)
  }
}

extension ComputedStyle {
  /// `align-content`. Initial value: `normal`.
  public var alignContent: ContentDistribution {
    get { flex.value.alignContent }
    set { flex.value.alignContent = newValue }
  }

  /// `align-items`. Initial value: `normal`.
  public var alignItems: ItemAlignment {
    get { flex.value.alignItems }
    set { flex.value.alignItems = newValue }
  }

  /// `align-self`. Initial value: `auto`.
  public var alignSelf: ItemAlignment {
    get { flex.value.alignSelf }
    set { flex.value.alignSelf = newValue }
  }

  /// `column-gap`. Initial value: `normal`.
  public var columnGap: Gap {
    get { flex.value.columnGap }
    set { flex.value.columnGap = newValue }
  }

  /// `flex-basis`. Initial value: `auto`.
  public var flexBasis: FlexBasis {
    get { flex.value.flexBasis }
    set { flex.value.flexBasis = newValue }
  }

  /// `flex-direction`. Initial value: `row`.
  public var flexDirection: FlexDirection {
    get { flex.value.flexDirection }
    set { flex.value.flexDirection = newValue }
  }

  /// `flex-grow`, a non-negative number. Initial value: 0.
  public var flexGrow: Double {
    get { flex.value.flexGrow }
    set { flex.value.flexGrow = newValue }
  }

  /// `flex-shrink`, a non-negative number. Initial value: 1.
  public var flexShrink: Double {
    get { flex.value.flexShrink }
    set { flex.value.flexShrink = newValue }
  }

  /// `flex-wrap`. Initial value: `nowrap`.
  public var flexWrap: FlexWrap {
    get { flex.value.flexWrap }
    set { flex.value.flexWrap = newValue }
  }

  /// `justify-content`. Initial value: `normal`.
  public var justifyContent: ContentDistribution {
    get { flex.value.justifyContent }
    set { flex.value.justifyContent = newValue }
  }

  /// `order`, an integer. Initial value: 0.
  public var order: Int {
    get { flex.value.order }
    set { flex.value.order = newValue }
  }

  /// `row-gap`. Initial value: `normal`.
  public var rowGap: Gap {
    get { flex.value.rowGap }
    set { flex.value.rowGap = newValue }
  }
}
