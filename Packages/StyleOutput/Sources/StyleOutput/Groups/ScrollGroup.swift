/// The properties that say how a scroll container scrolls: none of them
/// inherit. Nothing scrolls by them yet.
struct ScrollGroup: Hashable, Sendable {
  var overflowAnchor = OverflowAnchor.auto
  var scrollbarWidth = ScrollbarWidth.auto

  init() {}

  init(from container: KeyedDecodingContainer<StyleProperty>) throws {
    overflowAnchor = try container.value(of: .overflowAnchor, default: overflowAnchor)
    scrollbarWidth = try container.value(of: .scrollbarWidth, default: scrollbarWidth)
  }

  func encode(to container: inout KeyedEncodingContainer<StyleProperty>) throws {
    let initial = Self()
    try container.encode(overflowAnchor, as: .overflowAnchor, unless: initial.overflowAnchor)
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

  /// `scrollbar-width`, how thick the box's scrollbars are (CSS Scrollbars
  /// Styling 1). Initial value: `auto`.
  public var scrollbarWidth: ScrollbarWidth {
    get { scroll.value.scrollbarWidth }
    set { scroll.value.scrollbarWidth = newValue }
  }
}
