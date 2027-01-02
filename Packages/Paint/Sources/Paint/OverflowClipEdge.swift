import Layout
import StyleOutput

/// How far a box's overflow clip edge is outside its padding edge on each
/// side, from `overflow-clip-margin`; negative inside it.
///
/// [CSS Overflow 4, section 3.2](https://drafts.csswg.org/css-overflow-4/#overflow-clip-margin)
/// has a property for each side; what a scroll container makes of them is in
/// [CSS Overflow 3, section 3.2](https://drafts.csswg.org/css-overflow-3/#overflow-clip-margin).
struct OverflowClipEdge {
  let outset: EdgeSizes

  init(style: ComputedStyle, border: EdgeSizes, padding: EdgeSizes) {
    let isScrollContainer = [style.overflowX, style.overflowY].contains {
      $0 != .visible && $0 != .clip
    }
    func outset(_ margin: OverflowClipMargin, _ border: Double, _ padding: Double) -> Double {
      switch margin.box {
      // In a scroll container "the border-box value ignores any specified
      // offset (and [...] effectively acts as padding-box)".
      case .borderBox where isScrollContainer: return 0
      case .borderBox: return border + margin.offset
      case .contentBox: return clamped(margin.offset - padding)
      case .paddingBox: return clamped(margin.offset)
      }
    }
    /// In a scroll container "the overflow clip edge is clamped to stay
    /// within the element's padding box".
    func clamped(_ outset: Double) -> Double {
      isScrollContainer ? min(0, outset) : outset
    }
    self.outset = EdgeSizes(
      top: outset(style.overflowClipMarginTop, border.top, padding.top),
      right: outset(style.overflowClipMarginRight, border.right, padding.right),
      bottom: outset(style.overflowClipMarginBottom, border.bottom, padding.bottom),
      left: outset(style.overflowClipMarginLeft, border.left, padding.left)
    )
  }
}
