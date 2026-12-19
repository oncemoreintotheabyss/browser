import Infra

extension SelectorTree {
  /// No class satisfies anything: the default for a conformer that does
  /// not list its classes.
  @inlinable
  public func hasClass(where condition: (Substring) -> Bool, _ element: Element) -> Bool {
    false
  }
}

extension SelectorMatcher {
  /// Whether the element has a class that starts with `prefix` and goes
  /// on with at least one character that is not a hyphen (Selectors Level
  /// 5, section 2.1). In quirks mode the class is compared in ASCII
  /// lowercase and the prefix as written, as wpt expects.
  @inlinable
  func hasClass(withPrefix prefix: String, _ element: Element) -> Bool {
    let lowercasing = tree.isInQuirksModeDocument(element)
    return tree.hasClass(
      where: { name in
        let bytes = name.utf8.lazy.map { lowercasing ? $0.byteLowercased : $0 }
        guard bytes.starts(with: prefix.utf8) else { return false }
        let next = bytes.dropFirst(prefix.utf8.count).first
        return next != nil && next != UInt8(ascii: "-")
      },
      element
    )
  }
}
