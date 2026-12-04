import DisplayList
import StyleOutput

/// A box's min-content and max-content widths.
///
/// [CSS Box Sizing 3, section 5](https://drafts.csswg.org/css-sizing-3/#intrinsic-sizes):
/// the max-content width is "the narrowest inline size it could take while
/// fitting around its contents if none of the soft wrap opportunities within
/// the box were taken", and the min-content width "the narrowest inline size
/// it could take that doesn't lead to inline-dimension overflow that could
/// be avoided by choosing a larger size", which is "the largest min-content
/// contribution of its in-flow or floated children" for a block container.
struct IntrinsicSizes: Hashable, Sendable {
  var minimum: Double
  var maximum: Double

  static let zero = Self(minimum: 0, maximum: 0)
}

/// Works out intrinsic widths, for shrink-to-fit.
///
/// Percentages of the containing block's width resolve against 0 here, and
/// a width or `min-width` or `max-width` given as a percentage counts as
/// `auto` and as none, which is how CSS Box Sizing 3 (section 5.2.1) treats
/// percentages that would make the result cyclic.
struct IntrinsicWidths {
  let measurer: StyledTextMeasurer

  /// The widths of a block container's content box.
  func contentSizes(of box: Box) -> IntrinsicSizes {
    if box.children.contains(where: \.isInFlowBlockLevel) {
      // "The min-content inline size of a block container box is the largest
      // min-content contribution of its in-flow or floated children"; and
      // the same for max-content.
      return box.children.reduce(.zero) { sizes, child in
        let contribution = contribution(of: child)
        return IntrinsicSizes(
          minimum: max(sizes.minimum, contribution.minimum),
          maximum: max(sizes.maximum, contribution.maximum)
        )
      }
    }
    return IntrinsicSizes(
      minimum: lineWidth(of: box, available: 0, taking: \.minimum),
      maximum: lineWidth(of: box, available: .infinity, taking: \.maximum)
    )
  }

  /// A box's min-content and max-content contributions: its outer widths,
  /// margins included.
  func contribution(of box: Box) -> IntrinsicSizes {
    let style = box.style
    let edges = BoxEdges(style: style, containingBlockWidth: 0)
    let margins = [style.marginLeft, style.marginRight].reduce(0.0) {
      $0 + ($1.lengthPercentage?.resolved(against: 0) ?? 0)
    }
    func contentWidth(_ value: LengthPercentage?) -> Double? {
      guard let value, !value.hasPercentage else { return nil }
      let width = value.resolved(against: 0)
      return max(0, style.boxSizing == .borderBox ? width - edges.horizontal : width)
    }
    var sizes: IntrinsicSizes
    if let width = contentWidth(style.width.lengthPercentage) {
      sizes = IntrinsicSizes(minimum: width, maximum: width)
    } else {
      sizes = contentSizes(of: box)
    }
    if let maximum = contentWidth(style.maxWidth.lengthPercentage) {
      sizes = IntrinsicSizes(
        minimum: min(sizes.minimum, maximum), maximum: min(sizes.maximum, maximum))
    }
    if let minimum = contentWidth(style.minWidth.lengthPercentage) {
      sizes = IntrinsicSizes(
        minimum: max(sizes.minimum, minimum), maximum: max(sizes.maximum, minimum))
    }
    let outside = edges.horizontal + margins
    return IntrinsicSizes(minimum: sizes.minimum + outside, maximum: sizes.maximum + outside)
  }

  /// The width of the widest line when the box's inline content is broken
  /// into lines `available` wide: with no width, at every soft wrap
  /// opportunity, for min-content, and with infinite width, only at forced
  /// breaks, for max-content. Atomic inlines count with the contribution
  /// `taking` picks.
  private func lineWidth(
    of box: Box,
    available: Double,
    taking size: KeyPath<IntrinsicSizes, Double>
  ) -> Double {
    var builder = InlineContentBuilder(
      measurer: measurer,
      containingBlock: ContainingBlock(width: 0, height: nil, direction: box.style.direction),
      layoutAtomic: { atomic in
        let width = contribution(of: atomic)[keyPath: size]
        return LaidOutBlock(
          fragment: BoxFragment(
            kind: .atomicInline,
            node: atomic.node,
            borderBox: Rectangle(left: 0, top: 0, width: width, height: 0)
          ),
          marginTop: CollapsingMargin(),
          marginBottom: CollapsingMargin(),
          collapsesThrough: false
        )
      }
    )
    let content = builder.build(box.children)
    let widths = InlineWidths(content: content, measurer: measurer)
    var breaker = LineBreaker(widths: widths, available: available)
    var placement = HorizontalPlacement(widths: widths)
    let trimming = LineTrimming(measurer: measurer)
    var widest = 0.0
    for line in breaker.lines(of: content.items) {
      let (items, hangingWidth) = trimming.trimmed(line)
      widest = max(widest, placement.place(items).width - hangingWidth)
    }
    return widest
  }
}
