import DisplayList
import StyleOutput

/// The layout tree: what Layout produces and Paint consumes.
///
/// Every length is in CSS pixels. `root`'s rectangle is relative to the
/// top-left corner of the viewport with nothing scrolled, and every other
/// fragment's rectangle is relative to the top-left corner of its parent's.
///
/// Fragments name the styled node they came from. Paint reads that node's
/// computed style from the same `StyledTree` Layout was given.
public struct FragmentTree: Sendable, Hashable, Codable {
  /// The size of the viewport the document was laid out for, which is the
  /// size of the initial containing block.
  ///
  /// [CSS 2, section 10.1](https://drafts.csswg.org/css2/#containing-block-details)
  public var viewport: Size

  /// The root element's box, or nil when the document generates no boxes.
  public var root: BoxFragment?

  /// Creates a layout tree.
  public init(viewport: Size, root: BoxFragment?) {
    self.viewport = viewport
    self.root = root
  }
}
