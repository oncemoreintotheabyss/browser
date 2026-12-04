/// Margins and padding. None of them inherit.
struct SpacingGroup: Hashable, Sendable {
  var marginBottom = LengthPercentageOrAuto.zero
  var marginLeft = LengthPercentageOrAuto.zero
  var marginRight = LengthPercentageOrAuto.zero
  var marginTop = LengthPercentageOrAuto.zero
  var paddingBottom = LengthPercentage.zero
  var paddingLeft = LengthPercentage.zero
  var paddingRight = LengthPercentage.zero
  var paddingTop = LengthPercentage.zero

  init() {}

  init(from container: KeyedDecodingContainer<StyleProperty>) throws {
    marginBottom = try container.value(of: .marginBottom, default: marginBottom)
    marginLeft = try container.value(of: .marginLeft, default: marginLeft)
    marginRight = try container.value(of: .marginRight, default: marginRight)
    marginTop = try container.value(of: .marginTop, default: marginTop)
    paddingBottom = try container.value(of: .paddingBottom, default: paddingBottom)
    paddingLeft = try container.value(of: .paddingLeft, default: paddingLeft)
    paddingRight = try container.value(of: .paddingRight, default: paddingRight)
    paddingTop = try container.value(of: .paddingTop, default: paddingTop)
  }

  func encode(to container: inout KeyedEncodingContainer<StyleProperty>) throws {
    let initial = Self()
    try container.encode(marginBottom, as: .marginBottom, unless: initial.marginBottom)
    try container.encode(marginLeft, as: .marginLeft, unless: initial.marginLeft)
    try container.encode(marginRight, as: .marginRight, unless: initial.marginRight)
    try container.encode(marginTop, as: .marginTop, unless: initial.marginTop)
    try container.encode(paddingBottom, as: .paddingBottom, unless: initial.paddingBottom)
    try container.encode(paddingLeft, as: .paddingLeft, unless: initial.paddingLeft)
    try container.encode(paddingRight, as: .paddingRight, unless: initial.paddingRight)
    try container.encode(paddingTop, as: .paddingTop, unless: initial.paddingTop)
  }
}

extension ComputedStyle {
  /// `margin-bottom`. Initial value: 0.
  public var marginBottom: LengthPercentageOrAuto {
    get { spacing.value.marginBottom }
    set { spacing.value.marginBottom = newValue }
  }

  /// `margin-left`. Initial value: 0.
  public var marginLeft: LengthPercentageOrAuto {
    get { spacing.value.marginLeft }
    set { spacing.value.marginLeft = newValue }
  }

  /// `margin-right`. Initial value: 0.
  public var marginRight: LengthPercentageOrAuto {
    get { spacing.value.marginRight }
    set { spacing.value.marginRight = newValue }
  }

  /// `margin-top`. Initial value: 0.
  public var marginTop: LengthPercentageOrAuto {
    get { spacing.value.marginTop }
    set { spacing.value.marginTop = newValue }
  }

  /// `padding-bottom`, never negative. Initial value: 0.
  public var paddingBottom: LengthPercentage {
    get { spacing.value.paddingBottom }
    set { spacing.value.paddingBottom = newValue }
  }

  /// `padding-left`, never negative. Initial value: 0.
  public var paddingLeft: LengthPercentage {
    get { spacing.value.paddingLeft }
    set { spacing.value.paddingLeft = newValue }
  }

  /// `padding-right`, never negative. Initial value: 0.
  public var paddingRight: LengthPercentage {
    get { spacing.value.paddingRight }
    set { spacing.value.paddingRight = newValue }
  }

  /// `padding-top`, never negative. Initial value: 0.
  public var paddingTop: LengthPercentage {
    get { spacing.value.paddingTop }
    set { spacing.value.paddingTop = newValue }
  }
}
