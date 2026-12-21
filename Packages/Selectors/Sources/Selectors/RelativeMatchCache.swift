/// What `:has()` has answered during one matcher's pass: whether a relative
/// selector list matched when anchored at an element.
///
/// A rule such as `main:has(x) span` asks about the same anchor for every
/// `span` below it, and each answer may walk the whole subtree, so without
/// it matching is quadratic in the size of the subtree. The answers stay
/// right for as long as the matcher may be used: the tree, the scoping root,
/// and the element states do not change under it.
///
/// A class, so that the matcher's copies share it.
@usableFromInline
final class RelativeMatchCache<Element: Hashable> {
  @usableFromInline
  struct Key: Hashable {
    @usableFromInline var anchor: Element
    @usableFromInline var selectors: [RelativeSelector]

    @inlinable
    init(anchor: Element, selectors: [RelativeSelector]) {
      self.anchor = anchor
      self.selectors = selectors
    }
  }

  @usableFromInline var answers: [Key: Bool] = [:]

  @inlinable
  init() {}

  /// The answer for `selectors` at `anchor`, computed by `match` the first
  /// time it is asked for.
  @inlinable
  func answer(
    _ selectors: [RelativeSelector], anchoredAt anchor: Element, _ match: () -> Bool
  ) -> Bool {
    let key = Key(anchor: anchor, selectors: selectors)
    if let known = answers[key] { return known }
    let result = match()
    answers[key] = result
    return result
  }
}
