/// The properties that say how a scroll container scrolls: none of them
/// inherit. Nothing scrolls by them yet.
struct ScrollGroup: Hashable, Sendable {
  var overflowAnchor = OverflowAnchor.auto

  init() {}

  init(from container: KeyedDecodingContainer<StyleProperty>) throws {
    overflowAnchor = try container.value(of: .overflowAnchor, default: overflowAnchor)
  }

  func encode(to container: inout KeyedEncodingContainer<StyleProperty>) throws {
    let initial = Self()
    try container.encode(overflowAnchor, as: .overflowAnchor, unless: initial.overflowAnchor)
  }
}

extension ComputedStyle {
  /// `overflow-anchor`, whether the box may be a scroll anchor (CSS Scroll
  /// Anchoring 1). Initial value: `auto`.
  public var overflowAnchor: OverflowAnchor {
    get { scroll.value.overflowAnchor }
    set { scroll.value.overflowAnchor = newValue }
  }
}
