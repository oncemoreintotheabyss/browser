import StyleOutput

/// The style-contained elements the tree walk is inside: [CSS Containment
/// 2, section 3.4](https://drafts.csswg.org/css-contain-2/#containment-style).
/// Their subtrees scope `counter-increment` and `counter-set`: a change
/// there makes a new counter instead of changing one from outside. They
/// scope quotes too: the depth inside starts from the depth outside, and
/// goes back to it after the subtree.
struct StyleContainment {
  private struct Boundary {
    /// The contained element's styled node.
    var node: Int
    /// Its identity as a creator of counters.
    var creator: Int
    /// The quote depth before its subtree.
    var quoteDepth: Int
  }

  private var boundaries: [Boundary] = []

  /// The creator identity of the innermost contained element, or nil
  /// outside any. Creators are numbered in tree order, so a counter whose
  /// creator is at most this one was created outside the subtree (the
  /// element itself counts as outside it).
  var counterBoundary: Int? { boundaries.last?.creator }

  /// Whether an element with these computed values contains style: it has
  /// style containment and generates a principal box, unlike
  /// `display: contents` and `display: none`.
  static func applies(to style: ComputedStyle) -> Bool {
    guard style.contain.style else { return false }
    switch style.display {
    case .contents, .none: return false
    default: return true
    }
  }

  /// Enters a contained element's subtree, before its `::marker` and
  /// `::before`.
  mutating func enter(node: Int, creator: Int, quoteDepth: Int) {
    boundaries.append(Boundary(node: node, creator: creator, quoteDepth: quoteDepth))
  }

  /// Leaves an element's subtree, after its `::after`, and returns the
  /// quote depth from before it; nil when the element is not the innermost
  /// contained element.
  mutating func leave(node: Int) -> Int? {
    guard boundaries.last?.node == node else { return nil }
    return boundaries.removeLast().quoteDepth
  }
}
