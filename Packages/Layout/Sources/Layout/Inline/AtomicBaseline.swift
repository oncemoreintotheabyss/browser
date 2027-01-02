import StyleOutput

/// Where the baseline of an atomic inline is.
///
/// [CSS 2, section 10.8.1](https://drafts.csswg.org/css2/#propdef-vertical-align):
/// "The baseline of an inline-block is the baseline of its last line box in
/// the normal flow, unless it has either no in-flow line boxes or if its
/// overflow property has a computed value other than visible, in which case
/// the baseline is the bottom margin edge."
///
/// "The baseline of an inline-table is the baseline of the first row of the
/// table."
///
/// [CSS Inline 3, baseline-source](https://drafts.csswg.org/css-inline-3/#baseline-source):
/// `first` and `last` pick the first or the last line's baseline, and `auto` "specifies
/// last-baseline alignment for inline-block". The bottom margin edge of a box whose `overflow`
/// is not `visible` is kept for `auto` only, as css/css-inline's baseline-source tests expect.
struct AtomicBaseline {
  let block: LaidOutBlock
  let style: ComputedStyle

  /// The distance from the top margin edge down to the baseline.
  var ascent: Double {
    let fragment = block.fragment
    if let baseline = contentBaseline {
      return fragment.margin.top + baseline
    }
    return fragment.margin.top + fragment.borderBox.size.height + fragment.margin.bottom
  }

  /// The baseline `baseline-source` picks, down from the top of the border box, or nil when
  /// the box sits by its bottom margin edge.
  private var contentBaseline: Double? {
    // A box with layout containment "is treated as having no baseline"
    // (CSS Containment 2, section 3.3).
    guard !style.containsLayout else { return nil }
    let fragment = block.fragment
    switch style.baselineSource {
    case .first: return fragment.firstBaseline
    case .last: return fragment.lastBaseline
    case .auto where fragment.tableBaseline != nil: return fragment.tableBaseline
    case .auto:
      let visible = style.overflowX == .visible && style.overflowY == .visible
      return visible ? fragment.lastBaseline : nil
    }
  }
}

extension BoxFragment {
  /// The baseline of the first line box or table row in normal flow inside
  /// the box, measured down from the top of its border box, or nil when it
  /// has none.
  var firstBaseline: Double? {
    if let tableBaseline { return tableBaseline }
    for child in shownChildren {
      switch child {
      case .line(let line):
        return line.rectangle.origin.y + line.baseline
      case .box(let box) where box.kind == .block:
        if let baseline = box.firstBaseline {
          return box.borderBox.origin.y + baseline
        }
      case .box, .text:
        continue
      }
    }
    return nil
  }

  /// The baseline of the last line box in normal flow inside the box,
  /// measured down from the top of its border box, or nil when it has none.
  var lastBaseline: Double? {
    for child in shownChildren.reversed() {
      switch child {
      case .line(let line):
        return line.rectangle.origin.y + line.baseline
      case .box(let box) where box.kind == .block:
        if let baseline = box.lastBaseline {
          return box.borderBox.origin.y + baseline
        }
      case .box, .text:
        continue
      }
    }
    return nil
  }
}
