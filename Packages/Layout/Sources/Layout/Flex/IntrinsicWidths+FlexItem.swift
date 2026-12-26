import StyleOutput

extension IntrinsicWidths {
  /// A row flex item's main-size min-content and max-content
  /// contributions, outer widths.
  ///
  /// [CSS Flexible Box Layout 1, section 9.9.3](https://drafts.csswg.org/css-flexbox-1/#intrinsic-item-contributions):
  /// "The main-size min-content contribution of a flex item is the larger
  /// of its outer min-content size and outer preferred size if that is not
  /// an automatic size", and the same for max-content. "For this purpose,
  /// each contribution is capped by the item's flex base size if the item
  /// is not growable", floored by it if the item is not shrinkable, "and
  /// then further clamped by the item's min and max main sizes".
  ///
  /// As everywhere in intrinsic sizing, a percentage counts as `auto`.
  func flexItemContribution(of item: Box) -> IntrinsicSizes {
    let style = item.style
    let outside = Self.outside(of: item)
    // The item's containing block is not the one `containingBlockWidth` is the width of.
    let contents = IntrinsicWidths(measurer: measurer, definiteHeight: definiteHeight)
      .contentSizes(of: item)
    let preferred = Self.outerPreferredWidth(of: item, outside: outside) ?? 0
    let base = outerFlexBaseSize(of: item, contents: contents, outside: outside)
    let limits = mainSizeLimits(of: item, contents: contents, outside: outside)
    func clamped(_ content: Double) -> Double {
      var size = max(content + outside, preferred)
      if let base, style.flexGrow == 0 { size = min(size, base) }
      if let base, style.flexShrink == 0 { size = max(size, base) }
      return max(limits.minimum, min(size, limits.maximum))
    }
    return IntrinsicSizes(minimum: clamped(contents.minimum), maximum: clamped(contents.maximum))
  }

  /// Padding, border, and margins across, `auto` margins and percentages
  /// as 0.
  private static func outside(of box: Box) -> Double {
    let style = box.style
    let edges = BoxEdges(style: style, containingBlockWidth: 0)
    let margins = [style.marginLeft, style.marginRight].reduce(0.0) {
      $0 + ($1.lengthPercentage?.resolved(against: 0) ?? 0)
    }
    return edges.horizontal + margins
  }

  /// A length as an outer width, or nil for a percentage.
  private static func outerWidth(_ value: LengthPercentage, of box: Box, outside: Double)
    -> Double?
  {
    guard !value.hasPercentage else { return nil }
    let edges = BoxEdges(style: box.style, containingBlockWidth: 0)
    let width = value.resolved(against: 0)
    let content = max(0, box.style.boxSizing == .borderBox ? width - edges.horizontal : width)
    return content + outside
  }

  /// The outer preferred size, or nil when `width` is an automatic size
  /// or a percentage. The sizing keywords are left to the content sizes.
  private static func outerPreferredWidth(of box: Box, outside: Double) -> Double? {
    guard let value = box.style.width.lengthPercentage else { return nil }
    return outerWidth(value, of: box, outside: outside)
  }

  /// The outer flex base size, with no definite container size: a length
  /// `flex-basis`, or for `auto` a length `width`, and otherwise the
  /// max-content width. A percentage has nothing to resolve against, so
  /// there is no flex base size to cap or floor by (nil), as the
  /// Web-compatible algorithm needs: an item with
  /// `flex: 1 0 calc(70% - 10.5px)` still contributes its min-content
  /// width to its container's (wpt `intrinsic-size/row-compat-001.html`).
  private func outerFlexBaseSize(of box: Box, contents: IntrinsicSizes, outside: Double)
    -> Double?
  {
    let style = box.style
    var size: PreferredSize = .auto
    if case .size(let basis) = style.flexBasis { size = basis == .auto ? style.width : basis }
    if case .lengthPercentage(let value) = size {
      return Self.outerWidth(value, of: box, outside: outside)
    }
    return contents.maximum + outside
  }

  /// The outer min and max main sizes: `min-width`, or for `auto` the
  /// automatic minimum (section 4.5), and `max-width`.
  private func mainSizeLimits(of box: Box, contents: IntrinsicSizes, outside: Double)
    -> (minimum: Double, maximum: Double)
  {
    let style = box.style
    let maximum =
      style.maxWidth.lengthPercentage.flatMap {
        Self.outerWidth($0, of: box, outside: outside)
      } ?? .infinity
    var minimum = 0.0
    if let value = style.minWidth.lengthPercentage {
      minimum = Self.outerWidth(value, of: box, outside: outside) ?? 0
    } else if style.minWidth == .auto, !style.scrolls(horizontally: true) {
      let specified =
        style.width.lengthPercentage.flatMap { Self.outerWidth($0, of: box, outside: outside) }
        ?? .infinity
      minimum = min(contents.minimum + outside, specified, maximum)
    }
    return (minimum, max(minimum, maximum))
  }
}
