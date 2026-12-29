/// The properties that say how a scroll container scrolls: none of them
/// inherit. Nothing scrolls by them yet.
struct ScrollGroup: Hashable, Sendable {
  var overflowAnchor = OverflowAnchor.auto
  var overscrollBehaviorX = OverscrollBehavior.auto
  var overscrollBehaviorY = OverscrollBehavior.auto
  var overscrollContainerType = OverscrollContainerType.auto
  var scrollbarWidth = ScrollbarWidth.auto

  init() {}

  init(from container: KeyedDecodingContainer<StyleProperty>) throws {
    overflowAnchor = try container.value(of: .overflowAnchor, default: overflowAnchor)
    overscrollBehaviorX = try container.value(
      of: .overscrollBehaviorX, default: overscrollBehaviorX)
    overscrollBehaviorY = try container.value(
      of: .overscrollBehaviorY, default: overscrollBehaviorY)
    overscrollContainerType = try container.value(
      of: .overscrollContainerType, default: overscrollContainerType)
    scrollbarWidth = try container.value(of: .scrollbarWidth, default: scrollbarWidth)
  }

  func encode(to container: inout KeyedEncodingContainer<StyleProperty>) throws {
    let initial = Self()
    try container.encode(overflowAnchor, as: .overflowAnchor, unless: initial.overflowAnchor)
    try container.encode(
      overscrollBehaviorX, as: .overscrollBehaviorX, unless: initial.overscrollBehaviorX)
    try container.encode(
      overscrollBehaviorY, as: .overscrollBehaviorY, unless: initial.overscrollBehaviorY)
    try container.encode(
      overscrollContainerType,
      as: .overscrollContainerType,
      unless: initial.overscrollContainerType
    )
    try container.encode(scrollbarWidth, as: .scrollbarWidth, unless: initial.scrollbarWidth)
  }
}

extension ComputedStyle {
  /// `overflow-anchor`, whether the box may be a scroll anchor (CSS Scroll
  /// Anchoring 1). Initial value: `auto`.
  public var overflowAnchor: OverflowAnchor {
    get { scroll.value.overflowAnchor }
    set { scroll.value.overflowAnchor = newValue }
  }

  /// `overscroll-behavior-x`, what scrolling past the left or right edge
  /// does (CSS Overscroll Behavior 2). Initial value: `auto`.
  public var overscrollBehaviorX: OverscrollBehavior {
    get { scroll.value.overscrollBehaviorX }
    set { scroll.value.overscrollBehaviorX = newValue }
  }

  /// `overscroll-behavior-y`, what scrolling past the top or bottom edge
  /// does (CSS Overscroll Behavior 2). Initial value: `auto`.
  public var overscrollBehaviorY: OverscrollBehavior {
    get { scroll.value.overscrollBehaviorY }
    set { scroll.value.overscrollBehaviorY = newValue }
  }

  /// `overscroll-container-type` (CSS Overscroll Behavior 2). Initial
  /// value: `auto`.
  public var overscrollContainerType: OverscrollContainerType {
    get { scroll.value.overscrollContainerType }
    set { scroll.value.overscrollContainerType = newValue }
  }

  /// `scrollbar-width`, how thick the box's scrollbars are (CSS Scrollbars
  /// Styling 1). Initial value: `auto`.
  public var scrollbarWidth: ScrollbarWidth {
    get { scroll.value.scrollbarWidth }
    set { scroll.value.scrollbarWidth = newValue }
  }
}
