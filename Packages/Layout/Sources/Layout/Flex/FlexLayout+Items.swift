import DisplayList
import StyleOutput

extension FlexLayout {
  /// An item with its flex base size, hypothetical main size, and main
  /// size limits (section 9.2, step 3, and section 4.5), and for a column
  /// its width, which its height depends on.
  func prepared(_ item: FlexItem) -> FlexItem {
    var item = item
    let style = item.box.style
    if axes.isMainHorizontal {
      let sizes = ItemWidths(layout: self, item: item)
      item.flexBaseSize = sizes.flexBaseSize
      item.maximumMainSize = sizes.width(Self.size(style.maxWidth)) ?? .infinity
      item.minimumMainSize = sizes.minimum
    } else {
      item.crossSize = columnItemWidth(item)
      let sizes = ItemHeights(layout: self, item: item)
      item.flexBaseSize = sizes.flexBaseSize
      item.maximumMainSize = sizes.height(Self.size(style.maxHeight)) ?? .infinity
      item.minimumMainSize = sizes.minimum
    }
    item.hypotheticalMainSize = item.clamped(item.flexBaseSize)
    item.targetMainSize = item.hypotheticalMainSize
    return item
  }

  /// A column item's hypothetical cross size, before lines are known: its
  /// `width`, else fit-content (section 9.4, step 7). One that stretches
  /// takes its line's cross size later (step 11), once lines have theirs,
  /// unless it is known already (section 9.8): a replaced item's height,
  /// and so its flex base size, depends on it through its ratio.
  private func columnItemWidth(_ item: FlexItem) -> Double {
    if item.box.replaced != nil, let stretched = definiteStretchedCrossSize(of: item) {
      return stretched
    }
    let style = item.box.style
    let available = max(0, inside.width - item.crossMarginSum - item.edges.horizontal)
    let sizes = ItemWidths(layout: self, item: item)
    var width =
      sizes.width(style.width)
      ?? min(max(sizes.contents.minimum, available), sizes.contents.maximum)
    if let maximum = sizes.width(Self.size(style.maxWidth)) { width = min(width, maximum) }
    if let minimum = sizes.width(style.minWidth) { width = max(width, minimum) }
    return width
  }

  /// Lays an item out as a block at a content width, and at a content
  /// height when one is given (`min-height` and `max-height` still
  /// apply); the fragment's border box is at the origin. A replaced item
  /// whose width is `ratioWidth` takes its width from its height instead.
  func laidOut(
    _ item: FlexItem, width: Double, height: Double?, ratioWidth: Bool = false
  ) -> (BoxFragment, Point) {
    var unused = FloatContext()
    let box =
      item.box.replaced == nil
      ? item.box : Self.replaced(item, width: ratioWidth ? nil : width, height: height)
    let block = blockLayout.layout(
      box,
      in: inside,
      at: .origin,
      floats: &unused,
      width: BlockWidth.Solution(
        content: width,
        marginLeft: item.box.style.marginLeft.lengthPercentage?.resolved(against: inside.width)
          ?? 0,
        marginRight: item.box.style.marginRight.lengthPercentage?.resolved(against: inside.width)
          ?? 0),
      height: height
    )
    var fragment = block.fragment
    fragment.borderBox.origin = .zero
    return (fragment, block.relativeOffset)
  }

  /// The height an item's contents come to at a content width: laid out
  /// with `height`, `min-height`, and `max-height` as if `auto` and
  /// `none`, since its own sizes are not its content size.
  func contentHeight(of item: FlexItem, width: Double) -> Double {
    var contents = item
    contents.box.style.height = .auto
    contents.box.style.minHeight = .auto
    contents.box.style.maxHeight = .none
    return laidOut(contents, width: width, height: nil).0.borderBox.size.height
      - item.edges.vertical
  }
}

extension FlexLayout {
  /// A replaced item with the content sizes the algorithm gave it as its
  /// `width` and `height`, so that `ReplacedSize` keeps them and transfers
  /// one it was not given through the natural ratio.
  ///
  /// [Section 9.7](https://drafts.csswg.org/css-flexbox-1/#resolve-flexible-lengths):
  /// "Set each item's used main size to its target main size." Section
  /// 9.4, step 7: "Determine the hypothetical cross size of each item by
  /// performing layout with the used main size and the available space".
  /// Its own `width` and `height` would otherwise win over both.
  static func replaced(_ item: FlexItem, width: Double?, height: Double?) -> Box {
    var box = item.box
    let isBorderBox = box.style.boxSizing == .borderBox
    if let width {
      let specified = width + (isBorderBox ? item.edges.horizontal : 0)
      box.style.width = .lengthPercentage(.length(pixels: specified))
    }
    if let height {
      let specified = height + (isBorderBox ? item.edges.vertical : 0)
      box.style.height = .lengthPercentage(.length(pixels: specified))
    }
    return box
  }

  /// A `max-width` or `max-height` read as a size; `none` is `auto`.
  static func size(_ maximum: MaximumSize) -> PreferredSize {
    switch maximum {
    case .fitContent: .fitContent
    case .lengthPercentage(let value): .lengthPercentage(value)
    case .maxContent: .maxContent
    case .minContent: .minContent
    case .none: .auto
    }
  }
}
