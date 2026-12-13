extension SelectorTree {
  /// The level of an HTML `h1` to `h6` element: its digit. No
  /// `headingoffset` is applied; a tree that knows the attribute's effect
  /// implements this itself.
  @inlinable
  public func headingLevel(of element: Element) -> Int? {
    guard namespace(of: element) == "http://www.w3.org/1999/xhtml" else { return nil }
    switch localName(of: element) {
    case "h1": return 1
    case "h2": return 2
    case "h3": return 3
    case "h4": return 4
    case "h5": return 5
    case "h6": return 6
    default: return nil
    }
  }
}
