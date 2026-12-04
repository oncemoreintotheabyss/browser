/// The sizing properties and the inset properties. None of them inherit.
struct SizeGroup: Hashable, Sendable {
  var bottom = LengthPercentageOrAuto.auto
  var height = PreferredSize.auto
  var left = LengthPercentageOrAuto.auto
  var maxHeight = MaximumSize.none
  var maxWidth = MaximumSize.none
  var minHeight = PreferredSize.auto
  var minWidth = PreferredSize.auto
  var right = LengthPercentageOrAuto.auto
  var top = LengthPercentageOrAuto.auto
  var width = PreferredSize.auto

  init() {}

  init(from container: KeyedDecodingContainer<StyleProperty>) throws {
    bottom = try container.value(of: .bottom, default: bottom)
    height = try container.value(of: .height, default: height)
    left = try container.value(of: .left, default: left)
    maxHeight = try container.value(of: .maxHeight, default: maxHeight)
    maxWidth = try container.value(of: .maxWidth, default: maxWidth)
    minHeight = try container.value(of: .minHeight, default: minHeight)
    minWidth = try container.value(of: .minWidth, default: minWidth)
    right = try container.value(of: .right, default: right)
    top = try container.value(of: .top, default: top)
    width = try container.value(of: .width, default: width)
  }

  func encode(to container: inout KeyedEncodingContainer<StyleProperty>) throws {
    let initial = Self()
    try container.encode(bottom, as: .bottom, unless: initial.bottom)
    try container.encode(height, as: .height, unless: initial.height)
    try container.encode(left, as: .left, unless: initial.left)
    try container.encode(maxHeight, as: .maxHeight, unless: initial.maxHeight)
    try container.encode(maxWidth, as: .maxWidth, unless: initial.maxWidth)
    try container.encode(minHeight, as: .minHeight, unless: initial.minHeight)
    try container.encode(minWidth, as: .minWidth, unless: initial.minWidth)
    try container.encode(right, as: .right, unless: initial.right)
    try container.encode(top, as: .top, unless: initial.top)
    try container.encode(width, as: .width, unless: initial.width)
  }
}

extension ComputedStyle {
  /// `bottom`. Initial value: `auto`.
  public var bottom: LengthPercentageOrAuto {
    get { size.value.bottom }
    set { size.value.bottom = newValue }
  }

  /// `height`. Initial value: `auto`.
  public var height: PreferredSize {
    get { size.value.height }
    set { size.value.height = newValue }
  }

  /// `left`. Initial value: `auto`.
  public var left: LengthPercentageOrAuto {
    get { size.value.left }
    set { size.value.left = newValue }
  }

  /// `max-height`. Initial value: `none`.
  public var maxHeight: MaximumSize {
    get { size.value.maxHeight }
    set { size.value.maxHeight = newValue }
  }

  /// `max-width`. Initial value: `none`.
  public var maxWidth: MaximumSize {
    get { size.value.maxWidth }
    set { size.value.maxWidth = newValue }
  }

  /// `min-height`. Initial value: `auto`.
  public var minHeight: PreferredSize {
    get { size.value.minHeight }
    set { size.value.minHeight = newValue }
  }

  /// `min-width`. Initial value: `auto`.
  public var minWidth: PreferredSize {
    get { size.value.minWidth }
    set { size.value.minWidth = newValue }
  }

  /// `right`. Initial value: `auto`.
  public var right: LengthPercentageOrAuto {
    get { size.value.right }
    set { size.value.right = newValue }
  }

  /// `top`. Initial value: `auto`.
  public var top: LengthPercentageOrAuto {
    get { size.value.top }
    set { size.value.top = newValue }
  }

  /// `width`. Initial value: `auto`.
  public var width: PreferredSize {
    get { size.value.width }
    set { size.value.width = newValue }
  }
}
