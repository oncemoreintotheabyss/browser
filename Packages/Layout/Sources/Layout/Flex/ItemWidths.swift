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
    contents = IntrinsicWidths(measurer: layout.blockLayout.measurer).contentSizes(of: item.box)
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
    case .fitContent:
      let available =
        layout.inside.width - item.edges.horizontal
        - (layout.axes.isMainHorizontal ? item.mainMarginSum : item.crossMarginSum)
      return min(max(contents.minimum, available), contents.maximum)
    case .lengthPercentage(let value):
      let width = value.resolved(against: layout.inside.width)
      return max(0, style.boxSizing == .borderBox ? width - item.edges.horizontal : width)
    }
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
