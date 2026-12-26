import DisplayList
import StyleOutput

/// One grid item in its area: laid out at a width from its column tracks,
/// then, once rows are sized, stretched or aligned in its rows and placed.
///
/// `justify-self` and `align-self` (with `auto` the container's
/// `justify-items` and `align-items`, and `normal` as `stretch`) are
/// `stretch`, `start`, `end`, and `center`; the others are `start`.
struct GridItemLayout {
  let layout: GridLayout
  let item: Box
  let area: GridPlacement.Area
  /// The area's left edge and width, from the column tracks.
  let areaLeft: Double
  let areaWidth: Double
  let edges: BoxEdges
  private let margins: Margins

  /// An item's margins, nil for `auto`.
  private struct Margins {
    var left: Double?
    var right: Double?
    var top: Double?
    var bottom: Double?
  }
  private(set) var width: Double
  private(set) var fragment: BoxFragment?

  init(
    layout: GridLayout, item: Box, area: GridPlacement.Area, columns: [Double], columnGap: Double
  ) {
    self.layout = layout
    self.item = item
    self.area = area
    areaLeft = Self.start(of: area.columns, in: columns, gap: columnGap)
    let areaWidth = Self.size(of: area.columns, in: columns, gap: columnGap)
    self.areaWidth = areaWidth
    let style = item.style
    edges = BoxEdges(style: style, containingBlockWidth: areaWidth)
    let margin = { (value: LengthPercentageOrAuto) in
      value.lengthPercentage?.resolved(against: areaWidth)
    }
    margins = Margins(
      left: margin(style.marginLeft), right: margin(style.marginRight),
      top: margin(style.marginTop), bottom: margin(style.marginBottom))
    let available = max(
      0, areaWidth - (margins.left ?? 0) - (margins.right ?? 0) - edges.horizontal)
    let alignment = Self.alignment(style.justifySelf, layout.container.style.justifyItems)
    if let specified = style.width.lengthPercentage {
      let resolved = specified.resolved(against: areaWidth)
      width = max(0, style.boxSizing == .borderBox ? resolved - edges.horizontal : resolved)
    } else if alignment == .stretch, margins.left != nil, margins.right != nil {
      width = available
    } else {
      let contents = IntrinsicWidths(measurer: layout.blockLayout.measurer).contentSizes(of: item)
      width = min(max(contents.minimum, available), contents.maximum)
    }
    fragment = nil
    fragment = laidOut(height: nil)
  }

  /// The item's margin box height at its width.
  var outerHeight: Double {
    (fragment?.borderBox.size.height ?? 0) + (margins.top ?? 0) + (margins.bottom ?? 0)
  }

  /// Stretches or aligns the item in its rows and moves its fragment into
  /// place, relative to the container's border box.
  mutating func place(rows: [Double], rowGap: Double, origin: Point) {
    let areaTop = Self.start(of: area.rows, in: rows, gap: rowGap)
    let areaHeight = Self.size(of: area.rows, in: rows, gap: rowGap)
    let style = item.style
    let vertical = Self.alignment(style.alignSelf, layout.container.style.alignItems)
    if vertical == .stretch, style.height == .auto, margins.top != nil, margins.bottom != nil {
      let height = areaHeight - (margins.top ?? 0) - (margins.bottom ?? 0) - edges.vertical
      fragment = laidOut(height: max(0, height))
    }
    guard var placed = fragment else { return }
    let size = placed.borderBox.size
    let containerStyle = layout.container.style
    let horizontal = Self.alignment(style.justifySelf, containerStyle.justifyItems)
    let left = Self.offset(
      horizontal, free: areaWidth - size.width, start: margins.left, end: margins.right,
      isSafe: Self.isSafe(style.justifySelf, containerStyle.justifyItems))
    let top = Self.offset(
      vertical, free: areaHeight - size.height, start: margins.top, end: margins.bottom,
      isSafe: Self.isSafe(style.alignSelf, containerStyle.alignItems))
    placed.borderBox.origin = Point(
      x: origin.x + areaLeft + left, y: origin.y + areaTop + top)
    fragment = placed
  }

  private func laidOut(height: Double?) -> BoxFragment {
    var unused = FloatContext()
    var block = layout.blockLayout.layout(
      item,
      in: ContainingBlock(
        width: areaWidth, height: nil, direction: layout.container.style.direction),
      at: .origin, floats: &unused,
      width: BlockWidth.Solution(
        content: width, marginLeft: margins.left ?? 0, marginRight: margins.right ?? 0),
      height: height)
    block.fragment.borderBox.origin = .zero
    return block.fragment
  }

  /// Where a box goes across free space: `auto` margins take it first,
  /// then the alignment, which is the start for a `safe` one when the box
  /// overflows its area (CSS Box Alignment 3, section 4.4).
  private static func offset(
    _ alignment: ItemAlignmentKeyword, free: Double, start: Double?, end: Double?, isSafe: Bool
  ) -> Double {
    let used = free - (start ?? 0) - (end ?? 0)
    if start == nil, end == nil { return max(0, used) / 2 }
    if start == nil { return max(0, used) + (end == nil ? 0 : 0) }
    let margin = start ?? 0
    if isSafe, used < 0 { return margin }
    switch alignment {
    case .center: return margin + used / 2
    case .end, .flowEnd, .lastBaseline, .right, .selfEnd: return margin + used
    default: return margin
    }
  }

  /// A self-alignment's keyword with `auto` resolved to the container's
  /// items value and `normal` to `stretch`. `left` and `right` are `start`
  /// and `end`, as grids are laid out left to right.
  static func alignment(_ own: ItemAlignment, _ items: ItemAlignment) -> ItemAlignmentKeyword {
    let resolved = own.keyword == .auto ? items.keyword : own.keyword
    return resolved == .normal ? .stretch : resolved
  }

  /// Whether a self-alignment, `auto` resolved to the container's items value, is `safe`.
  static func isSafe(_ own: ItemAlignment, _ items: ItemAlignment) -> Bool {
    (own.keyword == .auto ? items : own).overflow == .safe
  }

  static func start(of tracks: Range<Int>, in sizes: [Double], gap: Double) -> Double {
    sizes.prefix(tracks.lowerBound).reduce(0, +) + gap * Double(tracks.lowerBound)
  }

  static func size(of tracks: Range<Int>, in sizes: [Double], gap: Double) -> Double {
    let spanned = tracks.clamped(to: 0..<sizes.count)
    return spanned.reduce(0.0) { $0 + sizes[$1] } + gap * Double(max(0, spanned.count - 1))
  }
}
