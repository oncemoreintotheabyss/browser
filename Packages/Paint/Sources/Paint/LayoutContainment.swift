import Layout
import StyleOutput

/// Whether layout containment applies to a box.
///
/// [CSS Containment 2, section 3.3](https://drafts.csswg.org/css-contain-2/#containment-layout):
/// `contain: layout` (and `content` and `strict`, which include it) makes
/// "the layout containment box" create a stacking context. The rest of it
/// (an independent formatting context, a containing block for absolute and
/// fixed boxes, no baseline) is Layout's; none of it clips.
enum LayoutContainment {
  static func applies(to kind: BoxFragmentKind, style: ComputedStyle) -> Bool {
    style.contain.layout && ContainableBox.accepts(kind, style: style)
  }
}
