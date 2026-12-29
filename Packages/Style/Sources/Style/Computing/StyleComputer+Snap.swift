import StyleOutput

extension StyleComputer {
  /// The Scroll Snap properties (CSS Scroll Snap 1 and 2): keywords as
  /// specified, `scroll-snap-align`'s inline axis the block axis's when
  /// left out, `scroll-margin` absolute lengths, and `scroll-padding` `auto`
  /// or a computed `<length-percentage>`.
  func computeSnap(
    _ value: SpecifiedValue, for property: StyleProperty, in style: inout ComputedStyle
  ) {
    let context = lengths(of: style)
    switch (property, value) {
    case (.scrollInitialTarget, .keyword(let keyword)):
      if let target = ScrollInitialTarget(rawValue: keyword) {
        style.update(\.scrollInitialTarget, to: target)
      }
    case (.scrollSnapAlign, .list(let parts)):
      if let align = Self.snapAlign(parts) { style.update(\.scrollSnapAlign, to: align) }
    case (.scrollSnapStop, .keyword(let keyword)):
      if let stop = ScrollSnapStop(rawValue: keyword) { style.update(\.scrollSnapStop, to: stop) }
    case (.scrollSnapType, _):
      if let type = Self.snapType(value) { style.update(\.scrollSnapType, to: type) }
    default:
      if let margin = Self.scrollMargins[property], case .length(let length) = value {
        style.update(margin, to: context.pixels(length))
      } else if let padding = Self.scrollPaddings[property],
        let computed = Self.scrollPadding(value, context)
      {
        style.update(padding, to: computed)
      }
    }
  }

  private static let scrollMargins:
    [StyleProperty: WritableKeyPath<ComputedStyle, Double> & Sendable] = [
      .scrollMarginBottom: \.scrollMarginBottom,
      .scrollMarginLeft: \.scrollMarginLeft,
      .scrollMarginRight: \.scrollMarginRight,
      .scrollMarginTop: \.scrollMarginTop,
    ]

  private static let scrollPaddings:
    [StyleProperty: WritableKeyPath<ComputedStyle, LengthPercentageOrAuto> & Sendable] = [
      .scrollPaddingBottom: \.scrollPaddingBottom,
      .scrollPaddingLeft: \.scrollPaddingLeft,
      .scrollPaddingRight: \.scrollPaddingRight,
      .scrollPaddingTop: \.scrollPaddingTop,
    ]

  private static func scrollPadding(_ value: SpecifiedValue, _ context: LengthContext)
    -> LengthPercentageOrAuto?
  {
    switch value {
    case .keyword("auto"): .auto
    case .length(let length): .lengthPercentage(context.lengthPercentage(length))
    default: nil
    }
  }

  /// `[ none | start | end | center ]{1,2}`: the inline axis the block
  /// axis's when left out.
  private static func snapAlign(_ parts: [SpecifiedValue]) -> ScrollSnapAlign? {
    let alignments = parts.compactMap { part -> ScrollSnapAlign.Alignment? in
      guard case .keyword(let keyword) = part else { return nil }
      return ScrollSnapAlign.Alignment(rawValue: keyword)
    }
    guard let block = alignments.first, alignments.count == parts.count else { return nil }
    return ScrollSnapAlign(block: block, inline: alignments.last ?? block)
  }

  /// `none`, or an axis and a strictness, `proximity` when left out.
  private static func snapType(_ value: SpecifiedValue) -> ScrollSnapType? {
    if value == .keyword("none") { return ScrollSnapType.none }
    guard case .list(let parts) = value, case .keyword(let axisName) = parts.first,
      let axis = ScrollSnapType.Axis(rawValue: axisName)
    else { return nil }
    guard parts.count == 2, case .keyword(let strictnessName) = parts[1] else {
      return .snaps(axis: axis, strictness: .proximity)
    }
    guard let strictness = ScrollSnapType.Strictness(rawValue: strictnessName) else { return nil }
    return .snaps(axis: axis, strictness: strictness)
  }
}
