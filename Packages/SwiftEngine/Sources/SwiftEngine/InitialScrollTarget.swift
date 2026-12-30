import DisplayList
import Layout
import StyleOutput

/// The page's initial scroll target, the element with `scroll-initial-target: nearest` it opens
/// scrolled to, and where that is.
///
/// https://drafts.csswg.org/css-scroll-snap-2/#initial-scroll-target
struct InitialScrollTarget {
  let fragmentTree: FragmentTree
  let styledTree: StyledTree

  /// Where the page is scrolled when the target, the first in tree order, is at the top of the
  /// view: its `scroll-margin-top` above it and the root's `scroll-padding-top` above that. Nil
  /// when the page has no target. Not limited to how far the page scrolls.
  var scrollPosition: Double? {
    let targets = ViewportBoxes(fragmentTree: fragmentTree, styledTree: styledTree)
      .borderBoxes { $0.scrollInitialTarget == .nearest }
    guard let root = styledTree.root,
      let (node, box) = targets.min(by: { $0.key < $1.key })
    else { return nil }
    let padding = styledTree.style(of: root).scrollPaddingTop.lengthPercentage?
      .resolved(against: fragmentTree.viewport.height)
    return box.origin.y - styledTree.style(of: node).scrollMarginTop - (padding ?? 0)
  }
}
