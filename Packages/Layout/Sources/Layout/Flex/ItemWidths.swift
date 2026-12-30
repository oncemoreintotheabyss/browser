import StyleOutput

/// A flex item's width properties as content widths, with its
/// min-content and max-content widths for `content`, the sizing keywords,
/// and its automatic minimum size.
struct ItemWidths {
  let layout: FlexLayout
  let item: FlexItem
  let contents: IntrinsicSizes

  init(layout: FlexLayout, item: FlexItem) {
    self.layout = layout
    self.item = item
    // A row item that stretches has a definite height already, which its
    // images' percentage heights, and so their widths, depend on.
    let definiteHeight =
      layout.axes.isMainHorizontal ? layout.definiteStretchedCrossSize(of: item) : nil
    let widths = IntrinsicWidths(
      measurer: layout.blockLayout.measurer,
      definiteHeight: definiteHeight
    )
    contents = widths.contentSizes(
      of: Self.unlimited(Self.ratioSized(item, height: definiteHeight)))
  }

  /// A replaced item that stretches to a definite height, with that
  /// height as its `height`, so its content widths come from it through
  /// its ratio. Section 9.2, step 3B: "If the flex item has an intrinsic
  /// aspect ratio, a used flex basis of content, and a definite cross
  /// size, then the flex base size is calculated from its inner cross size
  /// and the flex item's intrinsic aspect ratio."
  private static func ratioSized(_ item: FlexItem, height: Double?) -> Box {
    guard item.box.replaced != nil, let height else { return item.box }
    return FlexLayout.replaced(item, width: nil, height: height)
  }

  /// A replaced box with `width`, `min-width`, and `max-width` as `auto`
  /// and `none`: its content widths are then its natural width (or one
  /// transferred through its ratio), which "the flex base size is
  /// determined regardless of" its min and max main sizes (section 9.2,
  /// step 3) needs; they clamp the hypothetical main size instead. The
  /// automatic minimum's "content size suggestion is the min-content size
  /// in the main axis" (section 4.5), which a replaced box's own `width`
  /// does not change: that is the "specified size suggestion".
  private static func unlimited(_ box: Box) -> Box {
    guard box.replaced != nil else { return box }
    var box = box
    box.style.width = .auto
    box.style.minWidth = .auto
    box.style.maxWidth = .none
    return box
  }

  private var style: ComputedStyle { item.box.style }

  /// A width property's value as a content width, or nil for `auto`.
  /// Percentages are of the container's content width; `box-sizing`
  /// applies to lengths, not to the keywords.
  func width(_ size: PreferredSize) -> Double? {
    switch size {
    case .auto: return nil
    case .minContent: return contents.minimum
    case .maxContent: return contents.maximum
    case .fitContent: return min(max(contents.minimum, stretchFit), contents.maximum)
    case .lengthPercentage(let value):
      let width = value.resolved(against: layout.inside.width)
      return max(0, style.boxSizing == .borderBox ? width - item.edges.horizontal : width)
    case .stretch: return max(0, stretchFit)
    }
  }

  /// The container's content width, less the item's margins, borders, and
  /// padding: the stretch-fit width before it is floored at 0.
  private var stretchFit: Double {
    layout.inside.width - item.edges.horizontal
      - (layout.axes.isMainHorizontal ? item.mainMarginSum : item.crossMarginSum)
  }

  /// A row item's flex base size (section 9.2, step 3): its `flex-basis`,
  /// or its `width` for `auto`, or its max-content width for `content`.
  var flexBaseSize: Double {
    switch style.flexBasis {
    case .content: contents.maximum
    case .size(.auto): width(style.width) ?? contents.maximum
    case .size(let size): width(size) ?? contents.maximum
    }
  }

  /// A row item's minimum main size: `min-width`, or for `auto` the
  /// automatic minimum (section 4.5), the smaller of its min-content width
  /// and its specified width, within `max-width`; 0 when it scrolls
  /// horizontally ("for main-axis scroll containers the automatic minimum
  /// size is zero").
  var minimum: Double {
    guard style.minWidth == .auto else { return width(style.minWidth) ?? 0 }
    guard !style.scrolls(horizontally: true) else { return 0 }
    let suggestion = min(contents.minimum, width(style.width) ?? .infinity)
    return min(suggestion, width(FlexLayout.size(style.maxWidth)) ?? .infinity)
  }
}
