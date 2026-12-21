/// The tree a selector is matched against: everything ``SelectorMatcher``
/// asks about an element.
///
/// This package does not know the `DOM` package. Whoever owns a tree, the
/// real one or a test's, conforms a type to this protocol; the conformer for
/// `DOMTree` is in this package's tests, to copy.
///
/// The matcher is generic over the conforming type, and its matching code is
/// `@inlinable`, so the compiler specializes it for each tree: every
/// requirement below is a direct call, and can be inlined, in the loop that
/// matches selectors. Keep it that way. Do not pass `any SelectorTree`
/// around; an existential makes every one of these calls dynamic. Mark a
/// conformer's methods `@inlinable` when it is in a library.
///
/// Only elements appear here. A tree with other kinds of node (text,
/// comments) skips them in the sibling and child reads. An element is
/// never a pseudo-element.
public protocol SelectorTree {
  /// What names an element. It should be small and cheap to copy, compare,
  /// and hash: a row number, not a reference.
  associatedtype Element: Hashable

  // MARK: Structure

  /// The element's parent when that is an element, and `nil` when the
  /// element has no parent or its parent is a document or a fragment.
  func parent(of element: Element) -> Element?

  /// The nearest sibling before the element that is an element.
  func previousSibling(of element: Element) -> Element?

  /// The nearest sibling after the element that is an element.
  func nextSibling(of element: Element) -> Element?

  /// The element's first child that is an element. With
  /// ``nextSibling(of:)`` it is how `:has()` walks down the tree.
  func firstChild(of element: Element) -> Element?

  /// Whether the element is the root of a document, for `:root`: its parent
  /// is a document. An element without a parent is not a root.
  func isRoot(_ element: Element) -> Bool

  /// Whether the element is empty, for `:empty` (Selectors Level 4, section
  /// 13.2): it has no child elements and no text. Comments and processing
  /// instructions do not count. This is a question about nodes that are not
  /// elements, which is why it is asked whole.
  ///
  /// Level 4 also lets an element that holds only white space be empty. No
  /// browser does that, and web-platform-tests
  /// (`css/selectors/selectors-empty-001.xml`) expects such an element not
  /// to match, so a conformer should count white space as text until that
  /// changes.
  func isEmpty(_ element: Element) -> Bool

  // MARK: Names

  /// The element's local name, as the tree stores it.
  func localName(of element: Element) -> String

  /// The element's namespace, or `nil` when it is in none.
  func namespace(of element: Element) -> String?

  /// The element's ID, or `nil` when it has none.
  func id(of element: Element) -> String?

  /// Whether the element has the class `name`.
  ///
  /// - Parameter ignoringASCIICase: Whether ASCII letters match in either
  ///   case, which the matcher asks for in quirks mode.
  func hasClass(_ name: String, _ element: Element, ignoringASCIICase: Bool) -> Bool

  /// Whether any of the element's classes satisfies `condition`, for a
  /// class prefix selector (`.foo-*`). The matcher decides what a prefix
  /// match is. A default implementation answers `false`, so that a
  /// conformer that predates class prefix selectors matches none.
  func hasClass(where condition: (Substring) -> Bool, _ element: Element) -> Bool

  /// The value of the element's attribute with this local name and
  /// namespace (`nil` for an attribute in no namespace), or `nil` when it
  /// has no such attribute. The names are compared exactly; the matcher has
  /// already made `localName` lowercase where HTML says so.
  func attribute(_ localName: String, namespace: String?, of element: Element) -> String?

  /// The values of the element's attributes that have this local name and
  /// are in a namespace, whichever it is, for `[*|name]`. The attribute in
  /// no namespace is not among them; the matcher asks for it with
  /// ``attribute(_:namespace:of:)``. Rare, so it may allocate.
  func namespacedAttributes(_ localName: String, of element: Element) -> [String]

  // MARK: Document

  /// Whether the element is in the HTML namespace and its document is an
  /// HTML document. For such elements a selector's element and attribute
  /// names are compared in ASCII lowercase, and the values of some
  /// attributes without regard to ASCII case (HTML, "Case-sensitivity of
  /// selectors").
  func isHTMLElementInHTMLDocument(_ element: Element) -> Bool

  /// Whether the element's document is in quirks mode, where IDs and
  /// classes are compared without regard to ASCII case.
  func isInQuirksModeDocument(_ element: Element) -> Bool

  // MARK: What only the host knows

  /// Whether the element is in a state that the tree's shape does not
  /// show: hovered, focused, a link, checked, and so on.
  func hasState(_ state: ElementState, _ element: Element) -> Bool

  /// Whether the element is a custom element whose custom states include
  /// `name`, compared case-sensitively, for `:state()`.
  func hasCustomState(_ name: String, _ element: Element) -> Bool

  /// The element's content language as a BCP 47 language tag, for
  /// `:lang()`: in HTML, from the nearest `lang` attribute. `nil` or an
  /// empty string when the language is not known.
  func language(of element: Element) -> String?

  /// The element's directionality, for `:dir()`, or `nil` when the document
  /// language defines none.
  func directionality(of element: Element) -> Directionality?

  /// The element's heading level, for `:heading` and `:heading()`, or `nil`
  /// when it is not a heading element. In HTML, the digit of `h1` to `h6`,
  /// raised by the `headingoffset` attributes of its ancestors. A default
  /// implementation reads the digit and knows no offsets.
  func headingLevel(of element: Element) -> Int?
}

/// The directionality of an element: what `:dir()` selects on (Selectors
/// Level 4, section 7.1).
public enum Directionality: Sendable, Hashable {
  /// `:dir(ltr)`.
  case leftToRight
  /// `:dir(rtl)`.
  case rightToLeft
}
