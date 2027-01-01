import DisplayList
import StyleOutput
import Typesetting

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

  /// The widest the box gets around its contents when there is room, where that
  /// is not its max-content width: a table's, which its columns' percentages
  /// make wider, without that counting in a box around it.
  var fitContentLimit: Double?

  /// The shrink-to-fit width in `available`
  /// ([CSS 2, section 10.3.5](https://drafts.csswg.org/css2/#float-width)).
  func fitContent(_ available: Double) -> Double {
    min(max(minimum, available), fitContentLimit ?? maximum)
  }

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
  /// The content height of the box whose content sizes are asked for, when
  /// it is definite though its `height` is `auto` (a stretched flex item's,
  /// CSS Flexbox 1, section 9.8): the percentage heights of the replaced
  /// boxes it contains resolve against it. Boxes further down are measured
  /// without it.
  var definiteHeight: Double?
  /// The width of the containing block of the box whose content sizes are asked for, when its
  /// layout knows it: a grid container counts its `auto-fill` and `auto-fit` columns against a
  /// percentage `max-width` or `min-width` of it (CSS Grid Layout 2, section 7.2.3.2). Boxes
  /// further down are measured without it.
  var containingBlockWidth: Double?

  /// The widths of a block container's content box.
  func contentSizes(of box: Box) -> IntrinsicSizes {
    if let content = box.replaced {
      // A replaced box's content is as wide as its used width, worked out
      // with percentages as `auto`.
      let edges = BoxEdges(style: box.style, containingBlockWidth: 0)
      let width = ReplacedSize(of: box, content: content, edges: edges, in: nil).width
      return IntrinsicSizes(minimum: width, maximum: width)
    }
    if box.style.containsWidth, !box.children.isEmpty || !box.renderedLegends.isEmpty {
      // Size containment: the widths of the same box with no contents.
      var empty = box
      empty.children = []
      empty.renderedLegends = []
      return contentSizes(of: empty)
    }
    if let legend = box.renderedLegends.first {
      return fieldsetContentSizes(of: box, legend: legend)
    }
    if box.isFlexContainer { return flexContentSizes(of: box) }
    if box.isGridContainer { return gridContentSizes(of: box) }
    if box.isTable { return tableContentSizes(of: box) }
    if box.children.contains(where: \.isInFlowBlockLevel) {
      // "The min-content inline size of a block container box is the largest
      // min-content contribution of its in-flow or floated children"; and
      // the same for max-content. Absolutely positioned children
      // contribute nothing.
      let children = box.children.filter { !$0.isAbsolutelyPositioned }
      return children.reduce(.zero) { sizes, child in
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

  /// The widths of a fieldset with a rendered legend: the wider of the
  /// legend's contribution and the anonymous fieldset content box's widths
  /// ([HTML, section 15.3.13](https://html.spec.whatwg.org/multipage/rendering.html#the-fieldset-and-legend-elements)).
  private func fieldsetContentSizes(of box: Box, legend: Box) -> IntrinsicSizes {
    var contents = box
    contents.renderedLegends = []
    let own = contentSizes(of: contents)
    let legendSizes = contribution(of: legend)
    return IntrinsicSizes(
      minimum: max(own.minimum, legendSizes.minimum),
      maximum: max(own.maximum, legendSizes.maximum)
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
    // A sizing keyword's own size under a min-content and a max-content
    // constraint, from the box's contents, worked out once.
    var contents: IntrinsicSizes?
    func keyword(_ size: PreferredSize) -> IntrinsicSizes? {
      switch size {
      case .minContent, .maxContent, .fitContent:
        let own = contents ?? childContentSizes(of: box)
        contents = own
        if size == .minContent { return IntrinsicSizes(minimum: own.minimum, maximum: own.minimum) }
        if size == .maxContent { return IntrinsicSizes(minimum: own.maximum, maximum: own.maximum) }
        return own
      default: return nil
      }
    }
    var sizes: IntrinsicSizes
    if let width = contentWidth(style.width.lengthPercentage) {
      sizes = IntrinsicSizes(minimum: width, maximum: width)
    } else {
      sizes = keyword(style.width) ?? childContentSizes(of: box)
    }
    if let maximum = contentWidth(style.maxWidth.lengthPercentage) {
      sizes = IntrinsicSizes(
        minimum: min(sizes.minimum, maximum), maximum: min(sizes.maximum, maximum))
    } else if let maximum = keyword(PreferredSize(style.maxWidth)) {
      sizes = IntrinsicSizes(
        minimum: min(sizes.minimum, maximum.minimum), maximum: min(sizes.maximum, maximum.maximum))
    }
    if let minimum = contentWidth(style.minWidth.lengthPercentage) {
      sizes = IntrinsicSizes(
        minimum: max(sizes.minimum, minimum), maximum: max(sizes.maximum, minimum))
    } else if let minimum = keyword(style.minWidth) {
      sizes = IntrinsicSizes(
        minimum: max(sizes.minimum, minimum.minimum), maximum: max(sizes.maximum, minimum.maximum))
    }
    let outside = edges.horizontal + margins
    return IntrinsicSizes(minimum: sizes.minimum + outside, maximum: sizes.maximum + outside)
  }

  /// The content sizes of a box inside the one being measured: a replaced
  /// one's percentage height resolves against `definiteHeight`, and
  /// nothing further down knows it.
  private func childContentSizes(of box: Box) -> IntrinsicSizes {
    guard let content = box.replaced, let definiteHeight else {
      return IntrinsicWidths(measurer: measurer).contentSizes(of: box)
    }
    let edges = BoxEdges(style: box.style, containingBlockWidth: 0)
    let width = ReplacedSize(
      of: box,
      content: content,
      edges: edges,
      in: nil,
      definiteHeight: definiteHeight
    ).width
    return IntrinsicSizes(minimum: width, maximum: width)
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
      },
      layoutFloat: { float in
        LaidOutFloat(
          measuring: float, width: contribution(of: float)[keyPath: size],
          direction: box.style.direction)
      }
    )
    let content = builder.build(box.children, container: box.style)
    let stacked = available == 0
    let lines =
      content.paragraph.spans.isEmpty
      ? []
      : measurer.measurer.lines(of: Self.measured(content.paragraph), availableWidth: available)
    var floats = FloatWidths(content: content)
    var widest = 0.0
    var followsForcedBreak = false
    for (index, line) in lines.enumerated() {
      let indent = box.style.textIndent.indentation(
        isFirstLine: index == 0, followsForcedBreak: followsForcedBreak, in: 0)
      let width = floats.width(besideLineOf: line.width + indent, on: line, stacked: stacked)
      widest = max(widest, width)
      followsForcedBreak = line.endsWithForcedBreak
    }
    return max(widest, floats.width(besideLineOf: 0, on: nil, stacked: stacked))
  }

  /// The paragraph as it is measured: `overflow-wrap: break-word` adds no
  /// break opportunities to the min-content width (CSS Text 3, section
  /// 5.5), so it counts as `normal`.
  private static func measured(_ paragraph: Paragraph) -> Paragraph {
    var paragraph = paragraph
    if paragraph.style.overflowWrap == .breakWord {
      paragraph.style.overflowWrap = .normal
    }
    for index in paragraph.inlineBoxes.indices
    where paragraph.inlineBoxes[index].overflowWrap == .breakWord {
      paragraph.inlineBoxes[index].overflowWrap = .normal
    }
    return paragraph
  }
}

/// The widths of the floats on each line, for intrinsic widths: beside the
/// line's content for max-content, each alone for min-content.
private struct FloatWidths {
  let content: InlineContent
  private var met: Set<Int> = []

  init(content: InlineContent) {
    self.content = content
  }

  /// The width a line of `lineWidth` takes with the floats on `line` not
  /// counted yet (every one left, for nil): their widths and the line's
  /// side by side, or, when `stacked`, the widest of them.
  mutating func width(besideLineOf lineWidth: Double, on line: TextLine?, stacked: Bool) -> Double {
    var widths: [Double] = []
    for marker in content.markers {
      guard case .float(let index) = marker.kind, !met.contains(index) else { continue }
      if let line, marker.offset > line.range.upperBound { continue }
      met.insert(index)
      widths.append(content.floats[index].placement.size.width)
    }
    return stacked ? max(lineWidth, widths.max() ?? 0) : widths.reduce(lineWidth, +)
  }
}
