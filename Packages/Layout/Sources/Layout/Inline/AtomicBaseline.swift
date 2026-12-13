import StyleOutput

/// Where the baseline of an atomic inline is.
///
/// [CSS 2, section 10.8.1](https://drafts.csswg.org/css2/#propdef-vertical-align):
/// "The baseline of an inline-block is the baseline of its last line box in
/// the normal flow, unless it has either no in-flow line boxes or if its
/// overflow property has a computed value other than visible, in which case
/// the baseline is the bottom margin edge."
struct AtomicBaseline {
  let block: LaidOutBlock
  let style: ComputedStyle

  /// The distance from the top margin edge down to the baseline.
  var ascent: Double {
    let fragment = block.fragment
    let visible = style.overflowX == .visible && style.overflowY == .visible
    // A box with layout containment "is treated as having no baseline"
    // (CSS Containment 2, section 3.3).
    if visible, !style.containsLayout, let baseline = fragment.lastBaseline {
      return fragment.margin.top + baseline
    }
    return fragment.margin.top + fragment.borderBox.size.height + fragment.margin.bottom
  }
}

extension BoxFragment {
  /// The baseline of the first line box in normal flow inside the box,
  /// measured down from the top of its border box, or nil when it has none.
  var firstBaseline: Double? {
    for child in children {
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
    for child in children.reversed() {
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
