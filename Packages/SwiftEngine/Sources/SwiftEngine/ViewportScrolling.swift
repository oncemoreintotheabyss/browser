import StyleOutput
import SwiftUI

/// How the page's scroll view scrolls: the root element's scrolling properties, which CSS
/// applies to the viewport. Unlike `overflow`, the body's are not propagated to it.
struct ViewportScrolling {
  /// The root element's computed style; the initial values for a page with no root.
  let style: ComputedStyle

  /// `scrollbar-width: none` hides the scroll indicators, even beside a mouse, and the page
  /// still scrolls. `thin` is shown as `auto` is: SwiftUI has no thinner indicators.
  ///
  /// https://drafts.csswg.org/css-scrollbars-1/#scrollbar-width
  var indicators: ScrollIndicatorVisibility {
    style.scrollbarWidth == .none ? .never : .automatic
  }

  /// Whether the page may show that it was scrolled past its top or bottom: not under
  /// `overscroll-behavior: none` or `chain`. `contain` is about scroll chaining alone, and the
  /// page's scroll view is in no other.
  ///
  /// https://drafts.csswg.org/css-overscroll-1/#overscroll-behavior-properties
  var allowsBounce: Bool {
    switch style.overscrollBehaviorY {
    case .auto, .contain: true
    case .chain, .none: false
    }
  }

  /// SwiftUI has no value for no bounce: `basedOnSize` stops it only on a page that fits.
  var bounce: ScrollBounceBehavior { allowsBounce ? .automatic : .basedOnSize }
}

extension RenderedPage {
  var viewportScrolling: ViewportScrolling {
    let tree = styledDocument.tree
    return ViewportScrolling(style: tree.root.map(tree.style(of:)) ?? .initial)
  }
}
