/// The Scroll Snap properties: how a scroll container snaps, and where its
/// boxes snap. None of them inherit. Nothing snaps yet.
struct SnapGroup: Hashable, Sendable {
  var scrollInitialTarget = ScrollInitialTarget.none
  var scrollMarginBottom = 0.0
  var scrollMarginLeft = 0.0
  var scrollMarginRight = 0.0
  var scrollMarginTop = 0.0
  var scrollPaddingBottom = LengthPercentageOrAuto.auto
  var scrollPaddingLeft = LengthPercentageOrAuto.auto
  var scrollPaddingRight = LengthPercentageOrAuto.auto
  var scrollPaddingTop = LengthPercentageOrAuto.auto
  var scrollSnapAlign = ScrollSnapAlign.none
  var scrollSnapStop = ScrollSnapStop.normal
  var scrollSnapType = ScrollSnapType.none

  init() {}

  init(from container: KeyedDecodingContainer<StyleProperty>) throws {
    scrollInitialTarget = try container.value(
      of: .scrollInitialTarget, default: scrollInitialTarget)
    scrollMarginBottom = try container.value(of: .scrollMarginBottom, default: scrollMarginBottom)
    scrollMarginLeft = try container.value(of: .scrollMarginLeft, default: scrollMarginLeft)
    scrollMarginRight = try container.value(of: .scrollMarginRight, default: scrollMarginRight)
    scrollMarginTop = try container.value(of: .scrollMarginTop, default: scrollMarginTop)
    scrollPaddingBottom = try container.value(
      of: .scrollPaddingBottom, default: scrollPaddingBottom)
    scrollPaddingLeft = try container.value(of: .scrollPaddingLeft, default: scrollPaddingLeft)
    scrollPaddingRight = try container.value(of: .scrollPaddingRight, default: scrollPaddingRight)
    scrollPaddingTop = try container.value(of: .scrollPaddingTop, default: scrollPaddingTop)
    scrollSnapAlign = try container.value(of: .scrollSnapAlign, default: scrollSnapAlign)
    scrollSnapStop = try container.value(of: .scrollSnapStop, default: scrollSnapStop)
    scrollSnapType = try container.value(of: .scrollSnapType, default: scrollSnapType)
  }

  func encode(to container: inout KeyedEncodingContainer<StyleProperty>) throws {
    let initial = Self()
    try container.encode(
      scrollInitialTarget, as: .scrollInitialTarget, unless: initial.scrollInitialTarget)
    try container.encode(
      scrollMarginBottom, as: .scrollMarginBottom, unless: initial.scrollMarginBottom)
    try container.encode(scrollMarginLeft, as: .scrollMarginLeft, unless: initial.scrollMarginLeft)
    try container.encode(
      scrollMarginRight, as: .scrollMarginRight, unless: initial.scrollMarginRight)
    try container.encode(scrollMarginTop, as: .scrollMarginTop, unless: initial.scrollMarginTop)
    try container.encode(
      scrollPaddingBottom, as: .scrollPaddingBottom, unless: initial.scrollPaddingBottom)
    try container.encode(
      scrollPaddingLeft, as: .scrollPaddingLeft, unless: initial.scrollPaddingLeft)
    try container.encode(
      scrollPaddingRight, as: .scrollPaddingRight, unless: initial.scrollPaddingRight)
    try container.encode(scrollPaddingTop, as: .scrollPaddingTop, unless: initial.scrollPaddingTop)
    try container.encode(scrollSnapAlign, as: .scrollSnapAlign, unless: initial.scrollSnapAlign)
    try container.encode(scrollSnapStop, as: .scrollSnapStop, unless: initial.scrollSnapStop)
    try container.encode(scrollSnapType, as: .scrollSnapType, unless: initial.scrollSnapType)
  }
}
