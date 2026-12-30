import StyleOutput

/// A flex item's height properties as content heights, given its width,
/// with its content height for `content`, the sizing keywords, and its
/// automatic minimum size.
struct ItemHeights {
  let layout: FlexLayout
  let item: FlexItem
  /// The height the item's contents come to at its width.
  let contentHeight: Double

  init(layout: FlexLayout, item: FlexItem) {
    self.layout = layout
    self.item = item
    contentHeight = layout.contentHeight(of: item, width: item.crossSize)
  }

  private var style: ComputedStyle { item.box.style }

  /// A height property's value as a content height, or nil for `auto` and
  /// for a percentage or `stretch` of an indefinite height. The other
  /// keywords are the content height.
  func height(_ size: PreferredSize) -> Double? {
    switch size {
    case .auto: return nil
    case .fitContent, .maxContent, .minContent: return contentHeight
    case .lengthPercentage(let value):
      if value.hasPercentage, layout.inside.height == nil { return nil }
      let height = value.resolved(against: layout.inside.height ?? 0)
      return max(0, style.boxSizing == .borderBox ? height - item.edges.vertical : height)
    case .stretch:
      let margins = layout.axes.isMainHorizontal ? item.crossMarginSum : item.mainMarginSum
      return layout.inside.height.map { max(0, $0 - margins - item.edges.vertical) }
    }
  }

  /// A column item's flex base size: its `flex-basis`, or its `height` for
  /// `auto`, or its content height.
  var flexBaseSize: Double {
    switch style.flexBasis {
    case .content: contentHeight
    case .size(.auto): height(style.height) ?? contentHeight
    case .size(let size): height(size) ?? contentHeight
    }
  }

  /// A column item's minimum main size: `min-height`, or for `auto` the
  /// automatic minimum, the smaller of its content height and its
  /// specified height, within `max-height`; 0 when it scrolls vertically.
  var minimum: Double {
    guard style.minHeight == .auto else { return height(style.minHeight) ?? 0 }
    guard !style.scrolls(horizontally: false) else { return 0 }
    let suggestion = min(contentHeight, height(style.height) ?? .infinity)
    return min(suggestion, height(FlexLayout.size(style.maxHeight)) ?? .infinity)
  }
}
